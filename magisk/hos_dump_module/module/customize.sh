command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
ui_print "- Установлено. Перезагрузка НЕ нужна."
ui_print "- Нажми кнопку «Действие» у модуля HOS dump — снимет разделы в папку hos_dump."
