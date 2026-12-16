command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
ui_print "- Подбор высоты острова. Перезагрузка не нужна."
sh "$MODPATH/run.sh" show 2>&1 | while IFS= read -r l; do ui_print "$l"; done
ui_print "- Кнопка «Действие»: подъём 0 → 2 → 4 → 6 → 8 → 10 → 12 dp по кругу."
