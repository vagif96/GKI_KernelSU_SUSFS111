# hos_island_diag v2: runs only at install time, writes a report, then cancels its own install.
# Question: does a plugin written into /product (RW firmware) survive a reboot, and if not, why.
# Reads only, except a 1-line marker file /product/.hos_persist (written through a 2nd mount)
# that the next run checks after a reboot.
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
T=/product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
M=/data/adb/modules/hos_island
D=/data/media/0/Download
R=$D/hos_island_check.txt
MP=/dev/hos_diag
NEW=73409ee2746a291c3662ba9313d6095c
LS=/system/bin/ls; [ -x $LS ] || LS=ls
md5() { md5sum "$1" 2>/dev/null | awk '{print $1}'; }
name5() {
  case "$1" in
    73409ee2746a291c3662ba9313d6095c) echo "v2 (остров выше)" ;;
    5b20ba4144f2f67b8a78f60b8f8375e7) echo "старый (меню питания)" ;;
    "") echo "нет файла" ;;
    *) echo "другой ($1)" ;;
  esac
}
ui_print " "
ui_print "  Проверка: сохраняется ли запись в /product"
ui_print " "
rm -f "$D/hos_island_report.txt"
BOOT=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
DEV=$(awk '$2=="/product" && $3=="ext4" {print $1; exit}' /proc/mounts)
RDEV=$(readlink -f "$DEV" 2>/dev/null); B=${RDEV##*/}
DMN=$(cat /sys/block/$B/dm/name 2>/dev/null)
c1=$(md5 "$T")
st1=$(stat -c 'inode %i, size %s, mtime %y' "$T" 2>/dev/null)
c2=""; st2=""; mk_old=""; mk_new=""; rw=""
{
  echo "== $(date) device=$(getprop ro.product.device) build=$(getprop ro.build.version.incremental) boot_id=$BOOT"
  echo "uptime: $(cat /proc/uptime)"
  for p in ro.boot.slot_suffix ro.boot.veritymode ro.boot.verifiedbootstate ro.boot.vbmeta.device_state ro.virtual_ab.enabled ro.boot.dynamic_partitions sys.boot.reason persist.sys.boot.reason; do echo "$p=$(getprop $p)"; done
  echo "== /product in /proc/mounts"; awk '$2 ~ /^\/product/' /proc/mounts
  echo "== /product in init mountinfo"; grep -E ' /product( |/)' /proc/1/mountinfo
  echo "== device $DEV -> $RDEV ($B) dm name '$DMN' ro=$(cat /sys/block/$B/ro 2>/dev/null) size=$(cat /sys/block/$B/size 2>/dev/null)"
  echo "-- slaves: $($LS /sys/block/$B/slaves 2>/dev/null | tr '\n' ' ')"
  for s in $($LS /sys/block/$B/slaves 2>/dev/null); do echo "   $s: dm=$(cat /sys/block/$s/dm/name 2>/dev/null) ro=$(cat /sys/block/$s/ro 2>/dev/null)"; done
  if [ -n "$DMN" ]; then
    echo "-- dmctl table"; dmctl table "$DMN" 2>&1 | head -n 20
    echo "-- dmctl info"; dmctl info "$DMN" 2>&1 | head -n 10
  fi
  echo "-- all dm devices"; dmctl list devices 2>&1 | head -n 60
  echo "== lpdump (product)"; lpdump 2>/dev/null | grep -iE -A6 'Name: product' | head -n 30
  echo "== snapshot"; snapshotctl dump 2>&1 | head -n 25
  echo "== ext4 sysfs ($B)"
  for f in errors_count first_error_time first_error_func first_error_line first_error_ino first_error_block last_error_time last_error_func last_error_line lifetime_write_kbytes session_write_kbytes; do
    echo "$f=$(cat /sys/fs/ext4/$B/$f 2>/dev/null)"
  done
  echo "== plugin via /product: $(name5 "$c1"); $st1"
  $LS -la --full-time /product/app/MIUISystemUIPlugin 2>&1
  dumpsys package miui.systemui.plugin 2>/dev/null | grep -E 'codePath|versionCode|lastUpdateTime|timeStamp' | head -n 6
  p=$(pidof com.android.systemui)
  echo "-- SystemUI $p maps: $(grep -i MIUISystemUIPlugin /proc/$p/maps 2>/dev/null | awk '{print $5, $6}' | sort -u | tr '\n' ' ')"
  echo "== module $M"; $LS -la "$M" 2>&1
  echo "-- module.prop"; grep -E '^version' "$M/module.prop" 2>&1
  echo "-- orig.apk: $(md5 "$M/orig.apk")"
  echo "-- log"; cat "$M/log.txt" 2>&1; echo "-- log_prev"; cat "$M/log_prev.txt" 2>&1
  echo "-- modules: $($LS /data/adb/modules | tr '\n' ' ')"; echo "-- modules_update: $($LS /data/adb/modules_update 2>/dev/null | tr '\n' ' ')"
  echo "== plugin copies"; find /data/adb /cache /metadata -name '*SystemUIPlugin*' 2>/dev/null | while read f; do echo "$(md5 "$f") $(stat -c '%s %y' "$f") $f"; done
  echo "== dmesg (this boot): ext4 / I/O / dm"
  dmesg 2>/dev/null | grep -iE "EXT4-fs \($B\)|EXT4-fs.*$B|I/O error|buffer_io|$B" | tail -n 40
  echo "== previous boot kernel log (pstore)"; $LS -la /sys/fs/pstore 2>&1
  for f in /sys/fs/pstore/console-ramoops* /sys/fs/pstore/dmesg-ramoops*; do
    [ -f "$f" ] || continue
    echo "-- $f"; grep -aiE "EXT4-fs|I/O error|buffer_io|$B|hos_prod|remount" "$f" | tail -n 60
  done
} > "$R" 2>&1
# the same file read through a 2nd mount of the product device (= what is really on disk),
# and the marker of the previous run (does a write survive a reboot?)
if [ -n "$DEV" ]; then
  umount $MP 2>/dev/null; mkdir -p $MP
  if mount -t ext4 -o ro "$DEV" $MP 2>/dev/null; then sb=ro
  elif mount -t ext4 -o rw "$DEV" $MP 2>/dev/null; then sb=rw
  else sb=""; fi
  if [ -n "$sb" ]; then
    c2=$(md5 $MP/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk)
    st2=$(stat -c 'inode %i, size %s, mtime %y' $MP/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk 2>/dev/null)
    mk_old=$(cat $MP/.hos_persist 2>/dev/null)
    blockdev --setrw "$DEV" 2>/dev/null
    if mount -o remount,rw $MP 2>>"$R"; then
      echo "boot_id=$BOOT time=$(date '+%d.%m %H:%M:%S')" > $MP/.hos_persist && sync && mk_new=$(cat $MP/.hos_persist)
      rw=да
    else rw=нет; fi
    [ "$sb" = ro ] && mount -o remount,ro $MP 2>/dev/null
    umount $MP 2>/dev/null
  fi
  rmdir $MP 2>/dev/null
fi
{
  echo "== 2nd mount of $DEV: superblock was ${sb:-?} (mount failed if empty)"
  echo "plugin on disk: $(name5 "$c2"); $st2"
  echo "marker from previous run: ${mk_old:-none}"
  echo "remount rw: $rw; marker written now: ${mk_new:-no}"
  echo "== ext4 sysfs after: errors_count=$(cat /sys/fs/ext4/$B/errors_count 2>/dev/null)"
  dmesg 2>/dev/null | tail -n 15
} >> "$R" 2>&1
chown 1023:1023 "$R" 2>/dev/null; chmod 0664 "$R"; chcon u:object_r:media_rw_data_file:s0 "$R" 2>/dev/null

ui_print "- Плагин в /product: $(name5 "$c1")"
ui_print "  дата файла: $(stat -c %y "$T" 2>/dev/null | cut -d. -f1), inode $(stat -c %i "$T" 2>/dev/null)"
if [ -n "$c2" ]; then
  [ "$c2" = "$c1" ] && ui_print "- На диске тот же файл: да" || ui_print "- На диске ДРУГОЙ файл: $(name5 "$c2")"
else
  ui_print "- Прочитать раздел напрямую не удалось"
fi
case "$mk_old" in
  "") ui_print "- Метки прошлой проверки нет" ;;
  *"boot_id=$BOOT "*) ui_print "- Метка прошлой проверки: из этой же загрузки" ;;
  *) ui_print "- Метка прошлой проверки ПЕРЕЖИЛА перезагрузку: ${mk_old#*time=}" ;;
esac
[ -n "$mk_new" ] && ui_print "- Новая метка записана: ${mk_new#*time=}" || ui_print "- Новую метку записать не удалось (rw: ${rw:-?})"
ui_print "- Ошибок ext4: $(cat /sys/fs/ext4/$B/errors_count 2>/dev/null || echo ?)"
ui_print " "
ui_print "- Отчёт: Загрузки/hos_island_check.txt"
ui_print "  Пришли его, перезагрузись, поставь этот zip ещё раз"
ui_print "  и пришли скрин окна (покажет, сохранилась ли метка)."
abort "- Готово. Этот zip сам НЕ устанавливается (так задумано)."
