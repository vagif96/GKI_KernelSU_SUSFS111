command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
ui_print "- Ускоренная зарядка (100 Вт MAX) будет включаться сама:"
ui_print "  после загрузки, при каждом подключении/отключении зарядки"
ui_print "  и каждые 20 с во время зарядки. Тулбокс держать открытым не нужно."
settings put secure key_fast_charge_enabled 1 >/dev/null 2>&1 && ui_print "- Включено сейчас: key_fast_charge_enabled=$(settings get secure key_fast_charge_enabled 2>/dev/null)"
ui_print "- Перезагрузите телефон, чтобы запустилась служба модуля."
ui_print "- Статус и журнал: кнопка «Действие» у модуля."
