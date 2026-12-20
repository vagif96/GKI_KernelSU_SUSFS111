# One-shot: copies the system SystemUI APK to Download so it can be uploaded from the phone
# (Drive app). Runs at install time, then the install is stopped on purpose, no module is left.
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
command -v abort >/dev/null 2>&1 || abort() { ui_print "$1"; exit 1; }
R=${HOS_ROOT:-}
SRC=$R/system_ext/priv-app/MiuiSystemUI/MiuiSystemUI.apk
DST=$R/data/media/0/Download/MiuiSystemUI_34.apk
ui_print " "
ui_print "- Копирую SystemUI в Загрузки"
[ -f "$SRC" ] || abort "! Нет файла /system_ext/priv-app/MiuiSystemUI/MiuiSystemUI.apk"
mkdir -p "${DST%/*}"
rm -f "$DST"
cp "$SRC" "$DST" || abort "! Не удалось скопировать (мало места?)"
M1=$(md5sum "$SRC" | cut -d' ' -f1)
M2=$(md5sum "$DST" | cut -d' ' -f1)
SZ=$(stat -c %s "$DST" 2>/dev/null)
chown 1023:1023 "$DST" 2>/dev/null; chmod 0664 "$DST" 2>/dev/null
chcon u:object_r:media_rw_data_file:s0 "$DST" 2>/dev/null
[ "$M1" = "$M2" ] || { rm -f "$DST"; abort "! Копия не совпала с оригиналом, файл удалён"; }
ui_print "  Готово: Загрузки/MiuiSystemUI_34.apk"
ui_print "  размер $SZ байт"
ui_print "  md5 $M2"
if [ "$M2" = "c2be3657a4fd2ab61c9eee65f8626aa0" ]; then
  ui_print "  = SystemUI 3.4, тот самый"
else
  ui_print "  ! md5 не c2be3657 - другой SystemUI, всё равно пришли"
fi
ui_print " "
ui_print "  Ниже будет «ошибка установки» - так задумано:"
ui_print "  модуль не ставится, файл уже скопирован."
sleep 2
abort "  (модуль не устанавливается)"
