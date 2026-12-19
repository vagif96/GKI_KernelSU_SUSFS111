# hos_bake core, shared by customize.sh (KernelSU, phone running) and update-binary (recovery).
# Set before sourcing: HOS_ENV=ksu|rec, D=<dir with the zip contents>, ui_print; mode.sh (made by
# make_zip.py) sets HOS_MODE=bake|undo, the md5 of what is written and of what may be replaced.
#
# bake: island + status bar icons go into the system itself, no module needed afterwards
#   (recovery is the main way; under KernelSU it runs at install time and stops the install)
#   /product    MIUISystemUIPlugin.apk -> plugin v4 (island lift 4 dp by default, burn-in shift off)
#   /system_ext MiuiSystemUI.apk       -> 3 x 4 bytes in place: status_bar_padding_bottom 0 -> 20 dp
#                                         (+ the CRC of resources.arsc), size and the rest unchanged
#   the icons overlay android:hos_sbl is dropped (KernelSU: only after SystemUI is seen giving 20 dp
#   without it; recovery: its file is deleted), the hos_island module is detached WITHOUT its uninstall.sh (that one would put the old
#   plugin back)
# undo: plugin 5b20ba41 (power menu, no island changes) + SystemUI stock bytes, overlay dropped.
# Every file is checked by md5 before (only known versions are touched) and after writing.

PLG=app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
SUI=priv-app/MiuiSystemUI/MiuiSystemUI.apk
MPP=/dev/hos_bake_p
MPS=/dev/hos_bake_s
OVID=android:hos_sbl
RES=com.android.systemui:dimen/status_bar_padding_bottom
DATA=${HOS_DATA:-/data}
MOD=$DATA/adb/modules/hos_island

md5() { md5sum "$1" 2>/dev/null | awk '{print $1}'; }
inlist() { case " $2 " in *" $1 "*) return 0 ;; esac; return 1; }
# screen line: Russian on the phone, English in recovery (no Cyrillic font there); both in the report
say() {
  if [ "$HOS_ENV" = rec ]; then ui_print "$2"; else ui_print "$1"; fi
  echo "$1" >> "$REP"
}
note() { echo "  $1" >> "$REP"; }
pname() {
  case "$1" in
    "$P_V4") echo "v4 (вшитый: остров 4 dp)" ;;
    "$P_V3") echo "v3 (из модуля)" ;;
    "$P_V2") echo "v2 (старый, из модуля)" ;;
    "$P_0") echo "5b20ba41 (меню питания, остров как в стоке)" ;;
    "") echo "не найден" ;;
    *) echo "$1" ;;
  esac
}
sname() {
  case "$1" in
    "$S_0") echo "сток" ;;
    "$S_1") echo "значки +10 dp (вшито)" ;;
    "") echo "не найден" ;;
    *) echo "$1" ;;
  esac
}

# second mount of /product or /system_ext (RW ext4) for writing at $2; $3 = tag for part_close.
# On the running phone the partition stays read-only where it is mounted.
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
  # the 2nd mount has to match the superblock state (this RW firmware keeps it read-write)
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

# plugin: new copy next to it + rename (SystemUI keeps the old file open); in place if product is full
put_plugin() {
  F=$MPP/$PLG
  want=$(md5 "$1")
  ctx=$(ls -Z "$F" 2>/dev/null | awk '{print $1}'); case "$ctx" in u:*) ;; *) ctx=u:object_r:system_file:s0 ;; esac
  sz=$(stat -c %s "$1")
  fb=$(stat -f -c '%f %S' "$MPP" 2>/dev/null | awk '{ printf "%.0f", $1 * $2 }')
  if [ -n "$fb" ] && [ "$fb" -gt $((sz + 2097152)) ]; then
    cp -f "$1" "$F.hosnew" || { rm -f "$F.hosnew"; return 1; }
    chown 0:0 "$F.hosnew"; chmod 0644 "$F.hosnew"; chcon "$ctx" "$F.hosnew" 2>/dev/null
    sync
    [ "$(md5 "$F.hosnew")" = "$want" ] || { rm -f "$F.hosnew"; return 2; }
    mv -f "$F.hosnew" "$F" || { rm -f "$F.hosnew"; return 3; }
    note "plugin: replaced by rename"
  else
    cat "$1" > "$F" || return 1
    note "plugin: written in place (product free $fb B)"
  fi
  rm -rf "$MPP/app/MIUISystemUIPlugin/oat"
  sync
  [ "$(md5 "$F")" = "$want" ] || return 4
  return 0
}

# SystemUI: the 3 writes of sui.map, $1 = new (bake) or old (undo / roll back)
sui_write() {
  while read -r n off; do
    [ -n "$n" ] || continue
    dd if="$D/$n.$1" of="$MPS/$SUI" bs=1 seek="$off" count=4 conv=notrunc 2>/dev/null || return 1
  done < "$D/sui.map"
  sync
  return 0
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
ov_del() {
  cmd overlay disable --user 0 $OVID >/dev/null 2>&1
  if [ -f "$D/frro.jar" ]; then
    env_fix
    note "frro del: $(CLASSPATH="$D/frro.jar" /system/bin/app_process /system/bin hos.Frro del android hos_sbl com.android.systemui 2>&1 | tail -n 1)"
  fi
  rm -f $DATA/resource-cache/*hos_sbl* 2>/dev/null
  settings delete system hos_statusbar_offset >/dev/null 2>&1
}
lookup() { cmd overlay lookup --verbose com.android.systemui $RES 2>&1; }

# bake on the running phone: the overlay goes only if SystemUI resolves 20 dp from its own file
ov_bake() {
  st=$(cmd overlay list com.android.systemui 2>/dev/null | grep -F " $OVID")
  note "overlay before: ${st:-none}"
  case "$st" in *"[x]"*) on=1 ;; *) on=0 ;; esac
  [ $on = 1 ] && cmd overlay disable --user 0 $OVID >/dev/null 2>&1
  i=0
  while [ $i -lt 15 ]; do
    out=$(lookup)
    echo "$out" | grep -qE 'hos_sbl|\.frro' || break
    sleep 1; i=$((i + 1))
  done
  echo "$out" | sed 's/^/    /' >> "$REP"
  v=$(echo "$out" | tail -n 1)
  if [ "$v" = "$DIP" ] && ! echo "$out" | grep -qE 'hos_sbl|\.frro'; then
    if [ -n "$st" ]; then
      ov_del
      say "- Значки: +10 dp теперь в самом SystemUI ($v), наложение удалено" "- Icons: +10 dp now inside SystemUI ($v), overlay removed"
    else
      say "- Значки: +10 dp теперь в самом SystemUI ($v)" "- Icons: +10 dp now inside SystemUI ($v)"
    fi
    return 0
  fi
  [ $on = 1 ] && cmd overlay enable --user 0 $OVID >/dev/null 2>&1
  say "! Значки: SystemUI отдаёт «$v» без наложения" "! Icons: SystemUI gives $v without the overlay"
  if [ $on = 1 ]; then
    say "  наложение оставлено включённым, значки держит оно (как раньше)" "  overlay kept on"
  fi
  return 1
}

mod_detach() {
  rm -rf $DATA/adb/modules_update/hos_island 2>/dev/null
  [ -d $MOD ] || return 0
  # its uninstall.sh would put the old plugin back - emptied first, then the manager removes it
  : > $MOD/uninstall.sh 2>/dev/null
  : > $MOD/service.sh 2>/dev/null
  touch $MOD/disable $MOD/remove
  say "- Модуль hos_island удалится при перезагрузке (ничего не откатывая)" "- Module hos_island: removed on reboot (no rollback)"
}

hos_main() {
  SLOT=$(getprop ro.boot.slot_suffix 2>/dev/null); [ -z "$SLOT" ] && SLOT=_a
  if [ "$HOS_MODE" = bake ]; then
    P_FROM="$P_V3 $P_V2 $P_0 $P_OLD"; S_FROM=$S_0; S_TO=$S_1; SET=new; BACK=old
  else
    P_FROM="$P_V4 $P_V3 $P_V2 $P_OLD"; S_FROM=$S_1; S_TO=$S_0; SET=old; BACK=new
  fi
  : > "$REP"
  note "hos_bake $HOS_MODE, $HOS_ENV, slot $SLOT, $(date '+%d.%m %H:%M:%S')"
  [ "$(md5 "$D/MIUISystemUIPlugin.apk")" = "$P_NEW" ] || { say "! Архив повреждён, скачай заново" "! Zip damaged, download again"; return 1; }
  for n in val lcrc ccrc; do
    [ -s "$D/$n.new" ] && [ -s "$D/$n.old" ] || { say "! Архив повреждён, скачай заново" "! Zip damaged, download again"; return 1; }
  done
  part_open product $MPP P; r=$?
  [ $r = 0 ] || { say "! product не открылся на запись ($r) - нужна RW-прошивка" "! product not writable ($r) - RW firmware only"; return 1; }
  part_open system_ext $MPS S; r=$?
  [ $r = 0 ] || { part_close $MPP P; say "! system_ext не открылся на запись ($r)" "! system_ext not writable ($r)"; return 1; }
  cp0=$(md5 "$MPP/$PLG"); cs0=$(md5 "$MPS/$SUI")
  note "plugin $cp0, SystemUI $cs0"
  say "- Плагин сейчас: $(pname "$cp0")" "- Plugin now: $cp0"
  say "- SystemUI сейчас: $(sname "$cs0")" "- SystemUI now: $cs0"
  bad=0
  if [ -z "$cp0" ] || { [ "$cp0" != "$P_NEW" ] && ! inlist "$cp0" "$P_FROM"; }; then
    say "! Плагин незнакомый - не трогаю" "! Unknown plugin - not touched"; bad=1
  fi
  if [ -z "$cs0" ] || { [ "$cs0" != "$S_TO" ] && [ "$cs0" != "$S_FROM" ]; }; then
    say "! SystemUI незнакомый (другая версия прошивки?) - не трогаю" "! Unknown SystemUI - not touched"; bad=1
  fi
  if [ $bad = 1 ]; then
    part_close $MPS S; part_close $MPP P
    say "! Ничего не изменено" "! Nothing was changed"
    return 1
  fi
  rc=0
  if [ "$cp0" = "$P_NEW" ]; then
    say "- Плагин: уже стоит" "- Plugin: already in place"
  else
    put_plugin "$D/MIUISystemUIPlugin.apk"; r=$?
    if [ $r = 0 ]; then say "- Плагин записан: $(pname "$P_NEW")" "- Plugin written: $P_NEW"
    else say "! Плагин не записался ($r), сейчас $(md5 "$MPP/$PLG")" "! Plugin write failed ($r)"; rc=1; fi
  fi
  if [ "$cs0" = "$S_TO" ]; then
    say "- SystemUI: уже $(sname "$S_TO")" "- SystemUI: already done"
  else
    sui_write $SET; cs1=$(md5 "$MPS/$SUI")
    if [ "$cs1" = "$S_TO" ]; then
      say "- SystemUI: $(sname "$S_TO")" "- SystemUI patched: $S_TO"
    else
      # put the old 12 bytes back
      sui_write $BACK; cs2=$(md5 "$MPS/$SUI")
      say "! SystemUI не изменился ($cs1), возвращён: $(sname "$cs2")" "! SystemUI patch failed ($cs1), restored: $cs2"
      rc=1
    fi
  fi
  note "after: plugin $(md5 "$MPP/$PLG"), SystemUI $(md5 "$MPS/$SUI")"
  part_close $MPS S; part_close $MPP P
  if [ -d $DATA/adb ]; then
    mod_detach
    rm -rf $DATA/system/package_cache/* 2>/dev/null
    rm -f $DATA/dalvik-cache/arm64/*MIUISystemUIPlugin* 2>/dev/null
    note "package cache and plugin dalvik cache cleared"
    # recovery: no Android to ask, the overlay file is deleted and Android drops the overlay on boot
    if [ "$HOS_ENV" = rec ] && [ -n "$(ls $DATA/resource-cache/ 2>/dev/null | grep hos_sbl)" ]; then
      rm -f $DATA/resource-cache/*hos_sbl* 2>/dev/null
      say "- Наложение значков удалено" "- Icons overlay removed (icons now come from SystemUI itself)"
    fi
  else
    say "- /data не подключена: модуль hos_island удали в менеджере после загрузки" "- /data not readable here: after boot delete module hos_island in the root manager (safe now, nothing is rolled back)"
  fi
  if [ "$HOS_ENV" = ksu ] && [ $rc = 0 ]; then
    if [ "$HOS_MODE" = bake ]; then
      ov_bake || rc=2
    else
      [ -n "$(cmd overlay list com.android.systemui 2>/dev/null | grep -F " $OVID")" ] && ov_del && say "- Наложение значков удалено" "- Icons overlay removed"
    fi
  fi
  return $rc
}
