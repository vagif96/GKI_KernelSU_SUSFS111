# Root manager: all the work is done at install time, then the install is stopped on purpose,
# so no module is left behind (the same zip flashed in recovery runs update-binary instead).
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
command -v abort >/dev/null 2>&1 || abort() { ui_print "$1"; exit 1; }
D=$MODPATH
HOS_ENV=ksu
DL=${HOS_DATA:-/data}/media/0/Download
mkdir -p $DL
REP=$DL/hos_fix34.txt
. "$D/mode.sh"
. "$D/core.sh"
ui_print " "
ui_print "  $TITLE_RU"
ui_print " "
hos_main; rc=$?
chown 1023:1023 "$REP" 2>/dev/null; chmod 0664 "$REP" 2>/dev/null
ui_print " "
if [ $rc = 0 ]; then ui_print "- ГОТОВО. Перезагрузи телефон."
else ui_print "! Не всё получилось. Пришли Загрузки/hos_fix34.txt"; fi
ui_print " "
ui_print "  Ниже будет «ошибка установки» - так задумано:"
ui_print "  этот архив не ставится модулем."
ui_print " "
sleep 2
abort "  (модуль не устанавливается)"
