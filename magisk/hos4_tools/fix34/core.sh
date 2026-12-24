# hos_fix34 core, shared by customize.sh (root manager, phone running) and update-binary (recovery).
# Set before: HOS_ENV=ksu|rec, D=<dir with the zip contents>, REP, ui_print; mode.sh (make_zip.py)
# sets HOS_MODE=fix|undo, md5 of both files before/after and the size of the old Settings.apk.
#
#   /product    overlay/DevicesOverlay.apk      3 x 4 bytes in place (dov.map): status_bar_padding_bottom
#                                               20px -> 20dp, icons on the line of the island
#   /system_ext priv-app/Settings/Settings.apk  append.bin is added at the end (new classes4.dex + zip
#                                               directory): one title on the Wi-Fi QR screen
# Old bytes of Settings.apk are never touched: undo / roll back = cut the file to its old size.
# Files are checked by md5 before (only the known version is touched) and after writing.
DOV=overlay/DevicesOverlay.apk
SET=priv-app/Settings/Settings.apk
MPP=/dev/hos_fix_p
MPS=/dev/hos_fix_s
OVID=android:hos_sbl
DATA=${HOS_DATA:-/data}

md5() { md5sum "$1" 2>/dev/null | awk '{print $1}'; }
# screen line: Russian on the phone, English in recovery (no Cyrillic font there); both in the report
say() {
  if [ "$HOS_ENV" = rec ]; then ui_print "$2"; else ui_print "$1"; fi
  echo "$1" >> "$REP"
}
note() { echo "  $1" >> "$REP"; }

# second mount of /product or /system_ext (RW ext4) at $2; $3 = tag for part_close
part_open() {
  n=$1; mp=$2
  if [ "$HOS_ENV" = rec ]; then
    dev=/dev/block/mapper/$n$SLOT
    umount /$n 2>/dev/null; umount /system_root/$n 2>/dev/null
  else
    dev=$(awk -v m="/$n" '$2 == m && $3 == "ext4" { print $1; exit }' /proc/mounts)
  fi
  [ -n "$dev" ] && [ -e "$dev" ] || return 1
  note "$n: $dev"
  umount $mp 2>/dev/null; mkdir -p $mp
  blockdev --setrw "$dev" 2>/dev/null
  if mount -t ext4 -o ro "$dev" $mp 2>/dev/null; then eval "RO_$3=1"
  else eval "RO_$3=0"; mount -t ext4 -o rw "$dev" $mp 2>/dev/null || return 2; fi
  mount -o remount,rw $mp 2>/dev/null || { umount $mp 2>/dev/null; return 3; }
  return 0
}
part_close() {
  sync
  eval "r=\$RO_$2"
  [ "$r" = 1 ] && mount -o remount,ro $1 2>/dev/null
  umount $1 2>/dev/null; rmdir $1 2>/dev/null
}

# $1 = new|old: the 3 writes of dov.map; time stamp kept (SystemUI has the file open)
dov_write() {
  touch -r "$MPP/$DOV" "$D/stamp" 2>/dev/null
  while read -r n off; do
    [ -n "$n" ] || continue
    dd if="$D/$n.$1" of="$MPP/$DOV" bs=1 seek="$off" count=4 conv=notrunc 2>/dev/null || return 1
  done < "$D/dov.map"
  touch -r "$D/stamp" "$MPP/$DOV" 2>/dev/null
  sync
}
set_cut() {
  truncate -s "$SET_SIZE" "$MPS/$SET" 2>/dev/null || dd if=/dev/null of="$MPS/$SET" bs=1 seek="$SET_SIZE" count=0 2>/dev/null
  sync
}

do_dov() {
  if [ "$HOS_MODE" = fix ]; then a=$DOV_0; b=$DOV_1; w=new; back=old; else a=$DOV_1; b=$DOV_0; w=old; back=new; fi
  c=$(md5 "$MPP/$DOV"); note "DevicesOverlay $c"
  [ "$c" = "$b" ] && { say "- Значки: уже сделано" "- Icons: already done"; return 0; }
  [ "$c" = "$a" ] || { say "! Значки: DevicesOverlay другой версии, не трогаю" "! Icons: unknown DevicesOverlay, not touched"; return 1; }
  dov_write $w
  [ "$(md5 "$MPP/$DOV")" = "$b" ] && { say "- Значки: готово" "- Icons: done"; return 0; }
  dov_write $back
  note "DevicesOverlay after restore $(md5 "$MPP/$DOV")"
  say "! Значки: запись не удалась, файл возвращён" "! Icons: write failed, file restored"; return 1
}

do_set() {
  F=$MPS/$SET
  c=$(md5 "$F"); note "Settings $c"
  if [ "$HOS_MODE" = undo ]; then
    [ "$c" = "$SET_0" ] && { say "- Настройки: уже как раньше" "- Settings: already old"; return 0; }
    [ "$c" = "$SET_1" ] || { say "! Настройки другой версии, не трогаю" "! Unknown Settings, not touched"; return 1; }
    set_cut
    [ "$(md5 "$F")" = "$SET_0" ] && { say "- Настройки: возвращены" "- Settings: restored"; return 0; }
    say "! Настройки: откат не удался" "! Settings: undo failed"; return 1
  fi
  [ "$c" = "$SET_1" ] && { say "- Настройки, экран Wi-Fi: уже сделано" "- Settings, Wi-Fi title: already done"; return 0; }
  [ "$c" = "$SET_0" ] || { say "! Настройки другой версии, не трогаю" "! Unknown Settings, not touched"; return 1; }
  need=$(($(stat -c %s "$D/append.bin") + 4194304))
  fb=$(stat -f -c '%f %S' "$MPS" 2>/dev/null | awk '{ printf "%.0f", $1 * $2 }')
  note "system_ext free $fb, need $need"
  [ -n "$fb" ] && [ "$fb" -lt "$need" ] && { say "! Настройки: мало места в system_ext" "! Settings: no space in system_ext"; return 1; }
  cat "$D/append.bin" >> "$F"
  sync
  [ "$(md5 "$F")" = "$SET_1" ] && { say "- Настройки, экран Wi-Fi: готово" "- Settings, Wi-Fi title: done"; return 0; }
  set_cut
  note "Settings after restore $(md5 "$F")"
  say "! Настройки: запись не удалась, файл возвращён" "! Settings: write failed, file restored"; return 1
}

# app_process (frro.jar) needs the boot classpath; a root shell started by the manager may not have it
env_fix() {
  [ -n "$BOOTCLASSPATH" ] && return 0
  z=$(pidof zygote64 2>/dev/null || pidof zygote 2>/dev/null); z=${z%% *}
  [ -n "$z" ] && [ -r "/proc/$z/environ" ] || return 0
  for kv in $(tr '\0' '\n' < "/proc/$z/environ" | grep -E '^(BOOTCLASSPATH|DEX2OATBOOTCLASSPATH|SYSTEMSERVERCLASSPATH|ANDROID_[A-Z_]+)='); do
    export "$kv"
  done
}
# leftover of the old hos_island module: the overlay is registered but its file is gone
ov_clean() {
  [ -n "$(cmd overlay list com.android.systemui 2>/dev/null | grep -F "$OVID")" ] || return 0
  cmd overlay disable --user 0 $OVID >/dev/null 2>&1
  env_fix
  note "frro del: $(CLASSPATH="$D/frro.jar" /system/bin/app_process /system/bin hos.Frro del android hos_sbl com.android.systemui 2>&1 | tail -n 1)"
  rm -f $DATA/resource-cache/*hos_sbl* 2>/dev/null
  settings delete system hos_statusbar_offset >/dev/null 2>&1
  if cmd overlay list com.android.systemui 2>/dev/null | grep -qF "$OVID"; then
    say "- Остаток старого модуля выключен" "- Old overlay disabled"
  else
    say "- Остаток старого модуля убран" "- Old overlay removed"
  fi
}

hos_main() {
  SLOT=$(getprop ro.boot.slot_suffix 2>/dev/null); [ -z "$SLOT" ] && SLOT=_a
  : > "$REP"
  note "hos_fix34 $HOS_MODE, $HOS_ENV, slot $SLOT, $(date '+%d.%m %H:%M:%S')"
  [ "$(md5 "$D/append.bin")" = "$APP_MD5" ] && [ "$(cat "$D/dov.map" "$D"/*.old "$D"/*.new | md5sum | awk '{print $1}')" = "$DOV_SUM" ] ||
    { say "! Архив повреждён, скачай заново" "! Zip damaged, download again"; return 1; }
  rc=0
  part_open product $MPP P; r=$?
  if [ $r = 0 ]; then do_dov || rc=1; part_close $MPP P
  else say "! product не открылся на запись ($r)" "! product not writable ($r)"; rc=1; fi
  part_open system_ext $MPS S; r=$?
  if [ $r = 0 ]; then do_set || rc=1; part_close $MPS S
  else say "! system_ext не открылся на запись ($r)" "! system_ext not writable ($r)"; rc=1; fi
  [ -d $DATA/system/package_cache ] && rm -rf $DATA/system/package_cache/* 2>/dev/null
  if [ "$HOS_ENV" = ksu ]; then
    ov_clean
    am force-stop com.android.settings >/dev/null 2>&1
    note "padding_bottom now: $(cmd overlay lookup com.android.systemui com.android.systemui:dimen/status_bar_padding_bottom 2>&1 | tail -n 1)"
  fi
  return $rc
}
