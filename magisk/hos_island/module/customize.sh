# install time (root manager): writes plugin v3 into the product partition, keeps the old one in
# the module. Android sees it after a FULL reboot (MIUI overlay over /product/app caches the old file).
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
MODDIR=$MODPATH
. "$MODPATH/common.sh"
OLDM=/data/adb/modules/hos_island
WROTE=0
ui_print " "
ui_print "  Остров выше + меню питания (плагин v3), модуль v6.5"
ui_print " "
[ "$(md5 "$S")" = "$NEW" ] || abort "! Файл в архиве повреждён - скачай модуль заново."
# the bind of module v1 (SystemUI never saw it) is taken off so checks see the real file
i=0; while grep -q " $T " /proc/self/mountinfo 2>/dev/null && [ $i -lt 5 ]; do umount -l "$T" 2>/dev/null; i=$((i + 1)); done
prod_rw; r=$?
[ $r = 0 ] || abort "! Не открыть product на запись (код $r): прошивка не RW? Ничего не изменено."
F=$MP/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
c=$(md5 "$F")
if [ "$c" = "$NEW" ]; then
  ui_print "- Плагин v3 уже записан в product."
  if [ -f "$OLDM/orig.apk" ] && known_orig "$(md5 "$OLDM/orig.apk")"; then
    cp -f "$OLDM/orig.apk" "$BAK" && ui_print "- Копия старого плагина перенесена из прошлой версии модуля."
  elif [ "$(md5 "$BUNDLED")" = 5b20ba4144f2f67b8a78f60b8f8375e7 ]; then
    cp -f "$BUNDLED" "$BAK" && ui_print "- Для отката сохранён плагин 5b20ba41 из архива (меню питания)."
  fi
else
  known "$c" || { prod_done; abort "! Неизвестный плагин в product ($c) - не трогаю."; }
  [ -f "$BUNDLED" ] && [ "$(md5 "$BUNDLED")" != 5b20ba4144f2f67b8a78f60b8f8375e7 ] && { prod_done; abort "! Файл в архиве повреждён - скачай модуль заново."; }
  if [ "$c" = "$V2" ]; then
    # update from plugin v2: the backup stays the plugin from before v2
    if [ -f "$OLDM/orig.apk" ] && known_orig "$(md5 "$OLDM/orig.apk")"; then cp -f "$OLDM/orig.apk" "$BAK"
    elif [ "$(md5 "$BUNDLED")" = 5b20ba4144f2f67b8a78f60b8f8375e7 ]; then cp -f "$BUNDLED" "$BAK"; fi
    ui_print "- В product стоит плагин v2 - меняю на v3."
  else
    cp -f "$F" "$BAK"
    [ "$(md5 "$BAK")" = "$c" ] || { rm -f "$BAK"; prod_done; abort "! Не удалось сохранить старый плагин - ничего не изменено."; }
  fi
  put_plugin "$S"; r=$?
  if [ $r != 0 ]; then prod_done; abort "! Запись в product не удалась (код $r)."; fi
  ui_print "- Плагин v3 записан в product (старый сохранён в модуле)."
  WROTE=1
fi
# marker file of the check zip
rm -f "$MP/.hos_persist"
prod_done
rm -f "$S" "$BUNDLED"
clear_caches
[ -f "$BAK" ] || ui_print "! Копии старого плагина нет - при удалении модуля откатить нельзя."
if [ -d /data/adb/modules/hos_island_tune ]; then
  touch /data/adb/modules/hos_island_tune/remove
  ui_print "- Старый модуль hos_island_tune удалится при перезагрузке."
fi
ui_print "- Меню модуля (WebUI): высота острова и значков"
ui_print "  строки состояния кнопками +/-; после «Применить»"
ui_print "  панель перезапускается сама (2-5 с)."
ui_print "- v3: остров больше не сдвигается раз в минуту"
ui_print "  (защита OLED от выгорания); вернуть - в меню."
# the installed module gets the new menu right away (the root manager swaps the folder at reboot)
MENU=0
if [ "$WROTE" = 0 ] && [ -d "$OLDM" ] && [ -f "$OLDM/common.sh" ]; then
  mkdir -p "$OLDM/webroot"
  cp -f "$MODPATH/tune.sh" "$MODPATH/run.sh" "$MODPATH/common.sh" "$MODPATH/service.sh" "$MODPATH/uninstall.sh" "$MODPATH/frro.jar" "$OLDM/" && cp -f "$MODPATH/webroot/index.html" "$OLDM/webroot/" && MENU=1
fi
ui_print " "
if [ "$MENU" = 1 ]; then
  ui_print "- Меню уже обновлено - перезагрузка не нужна, открывай WebUI."
elif [ "$WROTE" = 1 ]; then
  ui_print "! Нужна ПОЛНАЯ перезагрузка: кнопка питания → «Перезагрузка»."
  ui_print "  Мягкая перезагрузка не подойдёт: MIUI держит старый"
  ui_print "  плагин в памяти, пока не перезапустится ядро."
else
  ui_print "- Перезагрузи телефон, чтобы появилось меню."
fi
ui_print "- Если SystemUI с новым плагином упадёт 2 раза за 3 минуты,"
ui_print "  модуль вернёт старый плагин и сам перезагрузит телефон."
ui_print "- Удалишь модуль - после полной перезагрузки вернётся старый плагин,"
ui_print "  а значки встанут на место."
