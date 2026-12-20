# One-shot (install time, then the install is stopped on purpose, no module is left):
# dumps the dynamic partitions of the ACTIVE slot into internal storage / hos_dump for the RW
# rebuild on the PC (the images are what the firmware installed, already unpacked), plus
# md5.txt: build, slot, file system of each partition, md5 of every image and of the files
# our mods replace (so the mods can be compared before the images are even copied).
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
command -v abort >/dev/null 2>&1 || abort() { ui_print "$1"; exit 1; }
R=${HOS_ROOT:-}
S=$(getprop ro.boot.slot_suffix)
D=$R/data/media/0/hos_dump
PARTS="system system_ext product odm vendor vendor_dlkm system_dlkm mi_ext mi_product"
FILES="/system_ext/priv-app/Settings/Settings.apk /system_ext/app/PowerKeeper/PowerKeeper.apk
/product/priv-app/MISettings/MISettings.apk /product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
/system_ext/priv-app/MiuiSystemUI/MiuiSystemUI.apk /system_ext/priv-app/Helper/Helper.apk
/product/etc/device_features/popsicle.xml /product/etc/build.prop
/odm/etc/audio_policy_engine_stream_volumes_mi.xml /odm/etc/camera/popsicle/bokehsettings.json"
mb() { awk -v b="$1" 'BEGIN { printf "%.0f", b / 1048576 }'; }
ui_print " "
ui_print "  Снимок разделов для пересборки"
ui_print " "
ui_print "- Сборка: $(getprop ro.build.version.incremental)  версия: $(getprop ro.roos.version)"
ui_print "- Слот: $S"
need=0
for p in $PARTS; do
  b=$R/dev/block/mapper/$p$S
  [ -e "$b" ] && need=$(awk -v a=$need -v s=$(blockdev --getsize64 "$b") 'BEGIN { printf "%.0f", a + s }')
done
free=$(df -k $R/data 2>/dev/null | awk 'NR > 1 { printf "%.0f", $4 * 1024; exit }')
ui_print "- Нужно: $(mb $need) МБ, свободно: $(mb ${free:-0}) МБ"
if [ -n "$free" ] && awk -v f=$free -v n=$need 'BEGIN { exit !(f < n + 1073741824) }'; then
  sleep 2; abort "! Мало места - освободи и поставь снова"
fi
mkdir -p "$D"; rm -f "$D"/*.img "$D/md5.txt" "$D/md5.tmp"
if ls $R/dev/block/mapper/ 2>/dev/null | grep -qE -- '-cow|-base'; then
  ui_print "- Обновление ещё сливается (merge) - это не мешает,"
  ui_print "  снимается уже новая система"
fi
ui_print "- Папка: Внутренняя память / hos_dump"
ui_print "- Не закрывай экран до слова «Готово» (5-10 минут)"
ui_print " "
for p in $PARTS; do
  b=$R/dev/block/mapper/$p$S
  if [ ! -e "$b" ]; then ui_print "  $p: раздела нет - пропуск"; continue; fi
  sz=$(blockdev --getsize64 "$b")
  fs=$(awk -v d="$(readlink -f "$b")" -v m="/$p" '($1 == d || $2 == m) && $3 != "overlay" { print $3; exit }' /proc/mounts)
  ui_print "  $p: $(mb $sz) МБ ${fs:+($fs)} - снимаю..."
  if ! dd if="$b" of="$D/$p.img" bs=4194304 2>/dev/null; then ui_print "    ! ошибка чтения"; continue; fi
  [ "$(stat -c %s "$D/$p.img")" = "$sz" ] || ui_print "    ! размер не совпал"
  m=$(md5sum "$D/$p.img" | cut -d' ' -f1)
  echo "$m  $p.img  $sz  ${fs:-?}" >> "$D/md5.tmp"
  ui_print "    ok, md5 ${m%${m#????????}}"
done
{
  echo "# slot $S  $(getprop ro.build.version.incremental)  $(getprop ro.roos.version)  $(date '+%Y-%m-%d %H:%M')"
  cat "$D/md5.tmp"
  echo "# files of our mods"
  for f in $FILES; do
    m=$(md5sum "$R$f" 2>/dev/null | cut -d' ' -f1)
    echo "${m:-missing}  $f  $(stat -c %s "$R$f" 2>/dev/null)"
  done
  echo "# app updates in /data over system apps"
  for k in com.android.settings com.miui.powerkeeper com.xiaomi.misettings miui.systemui.plugin com.android.systemui; do
    echo "$k: $(pm path $k 2>/dev/null | tr '\n' ' ')"
  done
} > "$D/md5.txt"
rm -f "$D/md5.tmp"
chown -R 1023:1023 "$D" 2>/dev/null; chmod 0775 "$D"; chmod 0664 "$D"/* 2>/dev/null
chcon -R u:object_r:media_rw_data_file:s0 "$D" 2>/dev/null
ui_print " "
ui_print "- Готово. hos_dump: образы *.img + md5.txt"
ui_print "  Пришли сначала md5.txt (он маленький) - по нему"
ui_print "  скажу, какие моды встанут как есть."
ui_print " "
ui_print "  Ниже будет «ошибка установки» - так задумано:"
ui_print "  модуль не ставится, снимок уже сделан."
sleep 2
abort "  (модуль не устанавливается)"
