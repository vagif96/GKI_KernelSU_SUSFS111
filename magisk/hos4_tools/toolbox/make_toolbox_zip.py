#!/usr/bin/env python3
"""Recovery zip: make the toolbox update the system copy (RW firmware).

usage: make_toolbox_zip.py <toolbox.apk> <out.zip>

* puts the APK into /system_ext/priv-app/Helper/Helper.apk of the current slot
  (only over the known built-in 4.1.5 or over itself), removes its stale oat;
* adds system_ext/etc/permissions/privapp-permissions-hos-toolbox.xml that allows
  every permission the APK requests (so a newer build with extra privileged
  permissions cannot stop the boot);
* removes the update copy in /data/app (only if it is this same build or the old
  built-in one), its dalvik cache and the package cache. App data and settings stay.
The zip also serves as the repack source: system_ext/... inside it = files to put
into the Kitchen project.
The package name is read from the APK at build time (not written in this file).
"""
import hashlib, re, sys, zipfile
from androguard.core.bytecodes.axml import AXMLPrinter

apk, out = sys.argv[1:3]
data = open(apk, 'rb').read()
new = hashlib.md5(data).hexdigest()
OLD = '5014a0d3d6c0c28393220a295c40fc44'   # built-in Helper.apk 4.1.5 (RW 3.3)
man = AXMLPrinter(zipfile.ZipFile(apk).read('AndroidManifest.xml')).get_xml().decode()
pkg = re.search(r'<manifest[^>]*\spackage="([^"]+)"', man).group(1)
ver = re.search(r'android:versionName="([^"]+)"', man).group(1)
perms = sorted(set(re.findall(r'<uses-permission[^>]*android:name="([^"]+)"', man)))
assert re.fullmatch(r'[A-Za-z0-9_.]+', pkg) and perms

xml = ('<?xml version="1.0" encoding="utf-8"?>\n'
       '<!-- hos4: toolbox in system_ext/priv-app/Helper - allow every permission it requests -->\n'
       '<permissions>\n'
       '    <privapp-permissions package="%s">\n' % pkg +
       ''.join('        <permission name="%s"/>\n' % p for p in perms) +
       '    </privapp-permissions>\n'
       '</permissions>\n')
xmd5 = hashlib.md5(xml.encode()).hexdigest()

README = """Тулбокс @VER@ как системное приложение (RW-прошивка 17 Pro Max)

1) Телефон: прошить этот zip в рекавери, потом перезагрузка в систему.
   - встроенный тулбокс 4.1.5 в system_ext заменяется на @VER@;
   - копия-обновление в /data удаляется (данные и настройки тулбокса остаются);
   - добавляется файл разрешений privapp-permissions-hos-toolbox.xml.
   Если в рекавери не смонтирован /data: после загрузки
   Настройки > Приложения > тулбокс > Удалить обновления.

2) Репак в Kitchen (папка проекта):
   - system_ext/priv-app/Helper/Helper.apk  - заменить файлом из этого zip;
     папку system_ext/priv-app/Helper/oat удалить, если она есть;
   - system_ext/etc/permissions/privapp-permissions-hos-toolbox.xml - новый файл,
     поэтому добавить по строке в конфиги:
       config/system_ext_fs_config:
         system_ext/etc/permissions/privapp-permissions-hos-toolbox.xml 0 0 0644
       config/system_ext_file_contexts:
         /system_ext/etc/permissions/privapp-permissions-hos-toolbox\\.xml u:object_r:system_file:s0

md5: Helper.apk @NEW@
     privapp-permissions-hos-toolbox.xml @XMD5@
"""
script = r'''#!/sbin/sh
# [4.0] Toolbox: the new build becomes the system copy, the update copy in /data is removed.
OUTFD=$2
ZIP=$3
ui_print() { echo "ui_print $1" > /proc/self/fd/$OUTFD; echo "ui_print" > /proc/self/fd/$OUTFD; }
NEW=@NEW@
OLD=@OLD@
XMD5=@XMD5@
PKG=@PKG@
APK=system_ext/priv-app/Helper/Helper.apk
XML=system_ext/etc/permissions/privapp-permissions-hos-toolbox.xml
MNT=/tmp/tb_sext
W=/tmp/tb_new
abort() { ui_print "! $1"; ui_print "! Nothing else was changed."; umount $MNT 2>/dev/null; rm -rf $W; exit 1; }
ui_print " "
ui_print "=========================================="
ui_print "  17 Pro Max - toolbox @VER@ -> system"
ui_print "=========================================="
slot=$(getprop ro.boot.slot_suffix)
[ -z "$slot" ] && slot=_a
DEV=/dev/block/mapper/system_ext$slot
[ -e "$DEV" ] || abort "$DEV not found"
rm -rf $W; mkdir -p $W
unzip -o "$ZIP" $APK $XML -d $W >/dev/null 2>&1
[ "$(md5sum $W/$APK 2>/dev/null | awk '{print $1}')" = "$NEW" ] || abort "zip is damaged - download it again"
[ "$(md5sum $W/$XML 2>/dev/null | awk '{print $1}')" = "$XMD5" ] || abort "zip is damaged - download it again"
umount /system_ext 2>/dev/null
umount /system_root/system_ext 2>/dev/null
umount $MNT 2>/dev/null
mkdir -p $MNT
blockdev --setrw "$DEV" 2>/dev/null
mount -t ext4 -o rw "$DEV" $MNT || abort "system_ext is not ext4 RW - this zip is only for the RW firmware"
T=$MNT/priv-app/Helper/Helper.apk
[ -f "$T" ] || abort "toolbox not found in system_ext"
ui_print "- system_ext mounted rw (slot $slot)"
cur=$(md5sum "$T" | awk '{print $1}')
if [ "$cur" = "$NEW" ]; then
  ui_print "- system copy: already @VER@"
else
  [ "$cur" = "$OLD" ] || abort "unknown toolbox in system_ext ($cur) - not replaced"
  ctx=$(ls -Z "$T" | awk '{print $1}')
  cp -f $W/$APK "$T" || abort "copy failed (space?) - flash the zip again"
  chown 0:0 "$T"; chmod 0644 "$T"; chcon "$ctx" "$T" 2>/dev/null
  sync
  [ "$(md5sum "$T" | awk '{print $1}')" = "$NEW" ] || abort "verify FAILED - flash the zip again"
  ui_print "- system copy: old 4.1.5 replaced by @VER@"
fi
rm -rf $MNT/priv-app/Helper/oat
X=$MNT/etc/permissions/privapp-permissions-hos-toolbox.xml
ref=$(ls $MNT/etc/permissions/*.xml 2>/dev/null | head -n 1)
xctx=u:object_r:system_file:s0
[ -n "$ref" ] && xctx=$(ls -Z "$ref" | awk '{print $1}')
cp -f $W/$XML "$X" && chown 0:0 "$X" && chmod 0644 "$X" && chcon "$xctx" "$X" 2>/dev/null
sync
[ "$(md5sum "$X" 2>/dev/null | awk '{print $1}')" = "$XMD5" ] || abort "permissions file verify FAILED - flash the zip again"
ui_print "- permissions file: ok"
umount $MNT
rm -rf $W
if [ -d /data/system ] && [ -d /data/app ]; then
  n=0; kept=0
  for d in /data/app/*/$PKG-*; do
    [ -d "$d" ] || continue
    m=$(md5sum "$d/base.apk" 2>/dev/null | awk '{print $1}')
    if [ "$m" = "$NEW" ] || [ "$m" = "$OLD" ]; then
      rm -rf "$d"; rmdir "${d%/*}" 2>/dev/null; n=$((n + 1))
    else
      kept=$((kept + 1)); ui_print "! update copy is another build ($m) - kept"
    fi
  done
  rm -f /data/dalvik-cache/arm64/*@priv-app@Helper@* 2>/dev/null
  rm -rf /data/system/package_cache/* 2>/dev/null
  ui_print "- update copy in /data removed: $n, kept: $kept"
  ui_print "- package cache and toolbox dalvik cache cleared"
  ui_print "- app data and settings are kept"
else
  ui_print "! /data not mounted - the update copy stays."
  ui_print "  After boot: Settings > Apps > toolbox > Uninstall updates."
fi
ui_print "- DONE. Reboot to system."
exit 0
'''
for k, v in {'@NEW@': new, '@OLD@': OLD, '@XMD5@': xmd5, '@PKG@': pkg, '@VER@': ver.split('-')[0]}.items():
    script = script.replace(k, v)
    README = README.replace(k, v)
assert all(ord(c) < 128 for c in script) and '@' not in script.replace('@priv-app@Helper@', '')
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('META-INF/com/google/android/update-binary', script)
    z.writestr('META-INF/com/google/android/updater-script', '#FLASHAFTERUPDATEV2\n')
    z.writestr(zipfile.ZipInfo('system_ext/priv-app/Helper/Helper.apk', (2026, 12, 16, 0, 0, 0)), data, zipfile.ZIP_STORED)
    z.writestr(zipfile.ZipInfo('system_ext/etc/permissions/privapp-permissions-hos-toolbox.xml', (2026, 12, 16, 0, 0, 0)), xml, zipfile.ZIP_DEFLATED)
    z.writestr(zipfile.ZipInfo('README_REPACK.txt', (2026, 12, 16, 0, 0, 0)), '\ufeff' + README.replace('\n', '\r\n'), zipfile.ZIP_DEFLATED)
print(out, 'apk', new, 'xml', xmd5, 'perms', len(perms))
