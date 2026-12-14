# Run the check once right at install; output goes to the install log
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
ui_print "- Проверка модов..."
MODDIR="$MODPATH" sh "$MODPATH/run.sh" 2>&1 | while IFS= read -r l; do ui_print "$l"; done
ui_print "- Повторить проверку: кнопка «Действие» у модуля."
