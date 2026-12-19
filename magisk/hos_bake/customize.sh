# KernelSU: all the work is done at install time, then the install is stopped on purpose,
# so no module is left behind (the same zip flashed in recovery runs update-binary instead).
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
command -v abort >/dev/null 2>&1 || abort() { ui_print "$1"; exit 1; }
D=$MODPATH
HOS_ENV=ksu
DL=${HOS_DATA:-/data}/media/0/Download
mkdir -p $DL
REP=$DL/hos_bake.txt
. "$D/mode.sh"
. "$D/core.sh"
ui_print " "
ui_print "  $TITLE_RU"
ui_print " "
hos_main; rc=$?
ui_print " "
case $rc in
  0) ui_print "- ГОТОВО. Перезагрузи телефон (обычная перезагрузка)."
     if [ "$HOS_MODE" = bake ]; then ui_print "  После неё остров и значки работают без модуля."
     else ui_print "  После неё остров и значки как в стоке."; fi ;;
  2) ui_print "- Остров записан. Перезагрузи телефон и пришли" ; ui_print "  Download/hos_bake.txt - разберу значки." ;;
  *) ui_print "! Не получилось. Пришли Download/hos_bake.txt" ;;
esac
ui_print " "
ui_print "  Ниже будет «ошибка установки» - так задумано:"
ui_print "  этот архив не ставится модулем, всё уже сделано."
ui_print " "
sleep 2
abort "  (модуль не устанавливается)"
