#!/usr/bin/env python3
"""Recovery zip: put the power-menu plugin into /product (RW ext4) of the current slot.
usage: make_plugin_zip.py <MIUISystemUIPlugin.apk> <out.zip> [title]"""
import hashlib, sys, zipfile
apk, out = sys.argv[1:3]
title = sys.argv[3] if len(sys.argv) > 3 else 'power menu plugin (3.3)'
new = hashlib.md5(open(apk, 'rb').read()).hexdigest()
OK = ('5b20ba4144f2f67b8a78f60b8f8375e7 442d79f2c8327526fa9b3997c2f60ffb 911dd461e675d81d2f7d4f5953585f3e '
      '661f510b60c5735cf2b9962e05c3df4f 73409ee2746a291c3662ba9313d6095c')
script = r'''#!/sbin/sh
# [4.0] Power menu plugin -> /product (RW firmware). Checks md5 before and after.
OUTFD=$2
ZIP=$3
ui_print() { echo "ui_print $1" > /proc/self/fd/$OUTFD; echo "ui_print" > /proc/self/fd/$OUTFD; }
NEW=@NEW@
OK="@OK@"
MNT=/tmp/pm_prod
W=/tmp/pm_new
abort() { ui_print "! $1"; ui_print "! Nothing else was changed."; umount $MNT 2>/dev/null; rm -rf $W; exit 1; }
ui_print " "
ui_print "=========================================="
ui_print "  17 Pro Max - @TITLE@"
ui_print "=========================================="
slot=$(getprop ro.boot.slot_suffix)
[ -z "$slot" ] && slot=_a
DEV=/dev/block/mapper/product$slot
[ -e "$DEV" ] || abort "$DEV not found"
rm -rf $W; mkdir -p $W
unzip -o "$ZIP" MIUISystemUIPlugin.apk -d $W >/dev/null 2>&1
[ "$(md5sum $W/MIUISystemUIPlugin.apk 2>/dev/null | awk '{print $1}')" = "$NEW" ] || abort "zip is damaged - download it again"
umount /product 2>/dev/null
umount /system_root/product 2>/dev/null
umount $MNT 2>/dev/null
mkdir -p $MNT
blockdev --setrw "$DEV" 2>/dev/null
mount -t ext4 -o rw "$DEV" $MNT || abort "product is not ext4 RW - this zip is only for the RW firmware"
T=$MNT/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
[ -f "$T" ] || abort "plugin not found in product"
ui_print "- product mounted rw (slot $slot)"
cur=$(md5sum "$T" | awk '{print $1}')
if [ "$cur" = "$NEW" ]; then
  ui_print "- plugin: already installed"
else
  case " $OK " in *" $cur "*) ;; *) abort "unknown plugin $cur - not replaced" ;; esac
  ctx=$(ls -Z "$T" | awk '{print $1}')
  cp -f $W/MIUISystemUIPlugin.apk "$T" || abort "copy failed - flash the zip again"
  chown 0:0 "$T"; chmod 0644 "$T"; chcon "$ctx" "$T" 2>/dev/null
  sync
  [ "$(md5sum "$T" | awk '{print $1}')" = "$NEW" ] || abort "verify FAILED - flash the zip again"
  ui_print "- plugin: installed ($ctx)"
fi
rm -rf $MNT/app/MIUISystemUIPlugin/oat
sync
umount $MNT
rm -rf $W
if [ -d /data/system ]; then
  rm -rf /data/system/package_cache/* 2>/dev/null
  rm -f /data/dalvik-cache/arm64/*MIUISystemUIPlugin* 2>/dev/null
  ui_print "- package cache and plugin dalvik cache cleared"
else
  ui_print "- /data not mounted: wipe Dalvik / ART Cache by hand"
fi
ui_print "- DONE. Reboot to system."
ui_print "  The old plugin update in /data is dropped by Android on boot."
exit 0
'''.replace('@NEW@', new).replace('@OK@', OK).replace('@TITLE@', title)
assert all(ord(c) < 128 for c in script)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('META-INF/com/google/android/update-binary', script)
    z.writestr('META-INF/com/google/android/updater-script', '#FLASHAFTERUPDATEV2\n')
    z.write(apk, 'MIUISystemUIPlugin.apk')
print(out, new)
