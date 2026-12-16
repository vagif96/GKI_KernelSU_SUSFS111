command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
ui_print "- Подбор высоты острова. Перезагрузка не нужна."
sh "$MODPATH/run.sh" show 2>&1 | while IFS= read -r l; do ui_print "$l"; done
ui_print "- Кнопка «Действие»: 0 → 2 → 4 → 6 → 8 dp по кругу."
ui_print "- Работает только с плагином из hos4_plugin_island_RECOVERY.zip."
