command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
ui_print "- Поиск настройки ускоренной зарядки (в системе ничего не меняется)..."
sh "$MODPATH/run.sh" 2>&1 | while IFS= read -r l; do ui_print "$l"; done
ui_print "- Перезагрузка не нужна. Модуль после этого можно удалить."
