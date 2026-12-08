#!/usr/bin/env python3
"""Build the [4.0] recovery zips (TWRP / OrangeFox) for the RW firmware of Xiaomi 17 Pro Max.

  all           restore real symlinks in system_ext + install patched APKs (md5-guarded)
  logo-install  copy /sdcard/about_logo.{png,jpg,jpeg,webp} to /product/media/about_logo.png
  logo-remove   delete /product/media/about_logo.png (the port logo comes back)

Examples
  build_recovery.py all --links links.txt \
      --apk "PowerKeeper v5|app/PowerKeeper/PowerKeeper.apk|PowerKeeper.apk|b3c8cdee...,828f45ab..." \
      --apk "Settings v8|priv-app/Settings/Settings.apk|Settings.apk|96516795...,e0ccb36f..." \
      --out hos4_ALL_RECOVERY.zip
  build_recovery.py logo-install --out hos4_about_logo_RECOVERY.zip

links.txt: one "/system_ext/... -> /target" per line (lines for other partitions are ignored).
--apk: "<name>|<path inside system_ext>|<local payload file>|<comma-separated md5s that may be replaced>".
The payload's own md5 is added automatically; a file already at that md5 is left alone,
an unknown md5 is skipped (never replaced).
"""
import argparse, hashlib, os, re, sys, zipfile

UI = r'''OUTFD=$2
ZIP=$3
ui_print() { echo "ui_print $1" > /proc/self/fd/$OUTFD; echo "ui_print" > /proc/self/fd/$OUTFD; }
'''

MOUNT = r'''slot=$(getprop ro.boot.slot_suffix)
[ -z "$slot" ] && slot=_a
DEV=/dev/block/mapper/@PART@$slot
[ -e "$DEV" ] || abort "$DEV not found"
umount /@PART@ 2>/dev/null
umount /system_root/@PART@ 2>/dev/null
umount $MNT 2>/dev/null
mkdir -p $MNT
blockdev --setrw "$DEV" 2>/dev/null
mount -t ext4 -o rw "$DEV" $MNT || abort "@PART@ is not ext4 RW - this zip is only for the RW firmware"
'''

ALL_HEAD = r'''#!/sbin/sh
# [4.0] All-in-one for the RW firmware (system_ext ext4): real symlinks + patched APKs.
# Every APK checks md5 first; an unknown version is skipped, a part already done is left as is.
''' + UI + r'''MNT=/tmp/all_se
W=/tmp/all_new
LOG=/tmp/hos4_all.log
: > $LOG
log() { echo "$1" >> $LOG; }
abort() { ui_print "! $1"; ui_print "! Stopped. Log: $LOG"; umount $MNT 2>/dev/null; exit 1; }
ui_print " "
ui_print "=========================================="
ui_print "  17 Pro Max 4.0 - ALL fixes (recovery)"
ui_print "=========================================="
rm -rf $W; mkdir -p $W
'''

ALL_LINKS = r'''[ -d $MNT/priv-app ] || abort "mounted, but this does not look like system_ext"
ui_print "- system_ext mounted rw (slot $slot)"
ok=0; skip=0; fail=0
fix() {
  f="$MNT${1#/system_ext}"; t="$2"
  if [ -L "$f" ]; then skip=$((skip+1)); return; fi
  if [ "$(head -c 10 "$f" 2>/dev/null)" != '!<symlink>' ]; then log "SKIP not a marker file: $1"; skip=$((skip+1)); return; fi
  ctx=$(ls -Z "$f" | awk '{print $1}')
  if rm -f "$f" && ln -s "$t" "$f"; then
    chcon -h "$ctx" "$f" 2>/dev/null
    log "OK   $1 -> $t [$ctx]"; ok=$((ok+1))
  else
    log "FAIL $1"; fail=$((fail+1))
  fi
}
'''

ALL_APK_FN = r'''put_apk() {
  name=$1; rel=$2; new=$3; okl=$4; src=$5
  T=$MNT/$rel
  if [ ! -f "$T" ]; then ui_print "! $name: not found - skipped"; return; fi
  cur=$(md5sum "$T" | awk '{print $1}')
  if [ "$cur" = "$new" ]; then ui_print "- $name: already installed"; return; fi
  case " $okl " in *" $cur "*) ;; *) ui_print "! $name: unknown version $cur - skipped"; return ;; esac
  d=${T%/*}
  [ -d "$d/oat" ] && rm -rf "$d/oat"
  ctx=$(ls -Z "$T" | awk '{print $1}')
  if cp -f "$src" "$T"; then
    chown 0:0 "$T"; chmod 0644 "$T"; chcon "$ctx" "$T" 2>/dev/null; sync
    if [ "$(md5sum "$T" | awk '{print $1}')" = "$new" ]; then ui_print "- $name: installed"; else ui_print "! $name: verify FAILED - flash this zip again"; fi
  else
    ui_print "! $name: copy FAILED - flash this zip again"
  fi
}
'''

ALL_TAIL = r'''sync
umount $MNT
rm -rf $W
if [ -d /data/system/package_cache ]; then
  rm -rf /data/system/package_cache/* 2>/dev/null
  ui_print "- package cache cleared"
fi
cp $LOG /sdcard/hos4_all.log 2>/dev/null
ui_print "- DONE. Reboot to system."
exit 0
'''

LOGO_INSTALL = r'''#!/sbin/sh
# [4.0] Put your picture into the "About phone" top card:
#   /sdcard/about_logo.png (or .jpg / .jpeg / .webp) -> /product/media/about_logo.png
''' + UI + r'''MNT=/tmp/lg_pr
abort() { ui_print "! $1"; umount $MNT 2>/dev/null; exit 1; }
ui_print " "
ui_print "=========================================="
ui_print "  17 Pro Max 4.0 - About phone picture"
ui_print "=========================================="
SRC=""
for f in /sdcard/about_logo.png /sdcard/about_logo.jpg /sdcard/about_logo.jpeg /sdcard/about_logo.webp \
         /data/media/0/about_logo.png /data/media/0/about_logo.jpg /data/media/0/about_logo.jpeg /data/media/0/about_logo.webp; do
  [ -f "$f" ] && { SRC="$f"; break; }
done
[ -z "$SRC" ] && abort "no /sdcard/about_logo.png (.jpg/.webp) - is internal storage decrypted in recovery?"
''' + MOUNT.replace('@PART@', 'product') + r'''[ -d $MNT/media ] || abort "product/media not found"
T=$MNT/media/about_logo.png
sz=$(wc -c < "$SRC")
[ "$sz" -gt 20000000 ] && abort "picture is larger than 20 MB - make it smaller"
ctx=$(ls -Zd $MNT/media | awk '{print $1}')
cp -f "$SRC" "$T" || abort "copy failed"
chown 0:0 "$T"; chmod 0644 "$T"
chcon "$ctx" "$T" 2>/dev/null
ui_print "- installed: $SRC ($sz bytes) [$ctx]"
sync
umount $MNT
ui_print "- DONE. Reboot, then open Settings > About phone."
exit 0
'''

LOGO_REMOVE = r'''#!/sbin/sh
# [4.0] Remove the custom "About phone" picture -> the port logo is shown again.
''' + UI + r'''MNT=/tmp/lg_rm
abort() { ui_print "! $1"; umount $MNT 2>/dev/null; exit 1; }
ui_print " "
ui_print "=========================================="
ui_print "  17 Pro Max 4.0 - restore port logo"
ui_print "=========================================="
''' + MOUNT.replace('@PART@', 'product') + r'''if [ -f $MNT/media/about_logo.png ]; then
  rm -f $MNT/media/about_logo.png && ui_print "- custom picture removed"
else
  ui_print "- no custom picture installed - nothing to remove"
fi
sync
umount $MNT
ui_print "- DONE. The port logo is shown again after reboot."
exit 0
'''


def md5(path):
    h = hashlib.md5()
    with open(path, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()


def write_zip(out, script, payloads=()):
    assert all(ord(c) < 128 for c in script), "script must be ASCII"
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        z.writestr('META-INF/com/google/android/update-binary', script)
        z.writestr('META-INF/com/google/android/updater-script', '#FLASHAFTERUPDATEV2\n')
        for name, path in payloads:
            z.write(path, name)
    print('wrote', out)


def build_all(a):
    links = []
    if a.links:
        for line in open(a.links, encoding='utf-8-sig'):
            line = line.strip()
            # accepts "/system_ext/a/b -> /t" and report.ps1's "system_ext\a\b -> /t [System]"
            m = re.fullmatch(r'(/?[A-Za-z0-9_./\\+@-]+) -> (/[A-Za-z0-9_./+@-]+)(?: \[.*\])?', line)
            if not m:
                continue
            src = '/' + m.group(1).replace('\\', '/').lstrip('/')
            if src.startswith('/system_ext/'):
                links.append((src, m.group(2)))
    apks = []
    for spec in a.apk or []:
        name, rel, path, oks = spec.split('|')
        new = md5(path)
        ok = [x for x in oks.split(',') if x] + [new]
        apks.append((name, rel, os.path.basename(path), path, new, ' '.join(ok)))
    s = ALL_HEAD
    for name, rel, base, path, new, ok in apks:
        s += f'unzip -o "$ZIP" {base} -d $W >/dev/null 2>&1\n'
        s += f'[ "$(md5sum $W/{base} 2>/dev/null | awk \'{{print $1}}\')" = "{new}" ] || abort "zip payload damaged ({base}) - download again"\n'
    s += MOUNT.replace('@PART@', 'system_ext') + ALL_LINKS
    s += '\n'.join(f"fix '{x}' '{y}'" for x, y in links) + '\n'
    if links:
        s += 'ui_print "- links: fixed $ok, already ok $skip, failed $fail"\n'
    s += ALL_APK_FN
    for name, rel, base, path, new, ok in apks:
        s += f'put_apk "{name}" {rel} {new} "{ok}" $W/{base}\n'
    s += ALL_TAIL
    print(f'{len(links)} links, {len(apks)} apks')
    write_zip(a.out, s, [(base, path) for name, rel, base, path, new, ok in apks])


def main():
    p = argparse.ArgumentParser()
    p.add_argument('kind', choices=['all', 'logo-install', 'logo-remove'])
    p.add_argument('--links')
    p.add_argument('--apk', action='append')
    p.add_argument('--out', required=True)
    a = p.parse_args()
    if a.kind == 'all':
        build_all(a)
    elif a.kind == 'logo-install':
        write_zip(a.out, LOGO_INSTALL)
    else:
        write_zip(a.out, LOGO_REMOVE)


if __name__ == '__main__':
    main()
