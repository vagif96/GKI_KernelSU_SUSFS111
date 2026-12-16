# install time (root manager): writes plugin v2 into /product (RW firmware), keeps the old one in the module
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
MODDIR=$MODPATH
. "$MODPATH/common.sh"
OLDM=/data/adb/modules/hos_island
ui_print " "
ui_print "  Остров выше + меню питания (плагин v2), версия 2"
ui_print " "
[ "$(md5 "$S")" = "$NEW" ] || abort "! Файл в архиве повреждён - скачай модуль заново."
# the bind of module v1 (SystemUI never saw it) is taken off so checks see the real file
i=0; while grep -q " $T " /proc/self/mountinfo 2>/dev/null && [ $i -lt 5 ]; do umount -l "$T" 2>/dev/null; i=$((i + 1)); done
prod_rw; r=$?
[ $r = 0 ] || abort "! Не открыть /product на запись (код $r): прошивка не RW? Ничего не изменено."
F=$MP/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
c=$(md5 "$F")
if [ "$c" = "$NEW" ]; then
  ui_print "- Плагин v2 уже в /product."
  if [ -f "$OLDM/orig.apk" ] && known "$(md5 "$OLDM/orig.apk")"; then
    cp -f "$OLDM/orig.apk" "$BAK" && ui_print "- Копия старого плагина перенесена из прошлой версии модуля."
  fi
else
  known "$c" || { prod_done; abort "! Неизвестный плагин в /product ($c) - не трогаю."; }
  cp -f "$F" "$BAK"
  [ "$(md5 "$BAK")" = "$c" ] || { rm -f "$BAK"; prod_done; abort "! Не удалось сохранить старый плагин - ничего не изменено."; }
  put_plugin "$S"; r=$?
  if [ $r != 0 ]; then prod_done; abort "! Запись в /product не удалась (код $r)."; fi
  ui_print "- Плагин v2 записан в /product (старый сохранён в модуле)."
  [ "$INPLACE" = 1 ] && ui_print "  (места в product мало - файл перезаписан на месте, SystemUI может мигнуть)"
fi
prod_done
rm -f "$S"
clear_caches
[ -f "$BAK" ] || ui_print "! Копии старого плагина нет - при удалении модуля откатить нельзя."
if [ -d /data/adb/modules/hos_island_tune ]; then
  touch /data/adb/modules/hos_island_tune/remove
  ui_print "- Старый модуль hos_island_tune удалится при перезагрузке."
fi
# apply right now: restart SystemUI, watch 30 s - if it keeps crashing, put the old plugin back
p=$(pidof com.android.systemui)
if [ -n "$p" ] && ! sui_loaded; then
  ui_print "- Перезапускаю SystemUI (панель мигнёт), проверяю 30 с..."
  kill "$p"
  n=0; t=0; last=""
  while [ $t -lt 30 ]; do
    sleep 2; t=$((t + 2))
    q=$(pidof com.android.systemui)
    [ -z "$q" ] && continue
    if [ -z "$last" ]; then last=$q; continue; fi
    [ "$q" != "$last" ] && { n=$((n + 1)); last=$q; }
  done
  if [ $n -ge 2 ]; then
    restore_orig; r=$?
    kill "$(pidof com.android.systemui)" 2>/dev/null
    abort "! SystemUI падал с новым плагином - вернул старый (код $r). Напиши мне."
  fi
  if sui_loaded; then ui_print "- SystemUI загрузил новый плагин: остров уже поднят на $(settings get system $K | sed 's/null/6/') dp."
  else ui_print "- SystemUI ещё не взял новый файл - подействует после перезагрузки."; fi
fi
ui_print "- Перезагрузи телефон, чтобы заработала кнопка «Действие»:"
ui_print "  подъём 0 → 2 → 4 → 6 → 8 → 10 → 12 dp по кругу, сразу видно."
ui_print "- Удалишь модуль - при перезагрузке вернётся старый плагин."
