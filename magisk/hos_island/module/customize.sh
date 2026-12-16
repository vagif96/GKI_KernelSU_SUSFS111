# install time (root manager): checks only, the plugin is applied on the next boot by post-fs-data.sh
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
MODDIR=$MODPATH
. "$MODPATH/common.sh"
ui_print " "
ui_print "  Остров выше + меню питания (плагин v2)"
ui_print " "
[ "$(md5 "$S")" = "$NEW" ] || abort "! Файл в архиве повреждён - скачай модуль заново."
c=$(md5 "$T")
if [ "$c" = "$NEW" ]; then
  ui_print "- Плагин v2 уже прошит в /product, модуль нужен только для подбора высоты."
else
  case " $OK " in *" $c "*) ;; *) abort "! Неизвестный плагин в /product ($c) - модуль не для этой прошивки." ;; esac
  ui_print "- Плагин в /product знакомый: после перезагрузки его заменит v2"
  ui_print "  (сам /product не меняется, удалишь модуль - вернётся старый)."
fi
P=$(pm path miui.systemui.plugin 2>/dev/null | head -n 1 | sed 's/^package://')
case "$P" in /data/*) ui_print "! Внимание: стоит обновление плагина в /data ($P) - оно перекроет v2." ;; esac
rm -rf /data/system/package_cache/* 2>/dev/null
rm -f /data/dalvik-cache/arm64/*MIUISystemUIPlugin* 2>/dev/null
ui_print "- Кэш пакетов очищен (первая загрузка будет чуть дольше)."
if [ -d /data/adb/modules/hos_island_tune ]; then
  touch /data/adb/modules/hos_island_tune/remove
  ui_print "- Старый модуль hos_island_tune удалится при перезагрузке (он больше не нужен)."
fi
sh "$MODPATH/run.sh" install 2>&1 | while IFS= read -r l; do ui_print "$l"; done
ui_print "- Перезагрузи телефон. Потом кнопка «Действие»:"
ui_print "  подъём 0 → 2 → 4 → 6 → 8 → 10 → 12 dp по кругу, сразу видно."
