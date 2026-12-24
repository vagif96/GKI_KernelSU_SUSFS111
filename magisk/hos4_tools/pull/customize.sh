# One-shot: copies one system file to Download so it can be uploaded from the phone.
# Runs at install time, then the install is stopped on purpose, no module is left.
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
command -v abort >/dev/null 2>&1 || abort() { ui_print "$1"; exit 1; }
R=${HOS_ROOT:-}
F=/product/overlay/DevicesOverlay.apk
SRC=$R$F
DST=$R/data/media/0/Download/${F##*/}
ui_print " "
ui_print "- Копирую ${F##*/} в Загрузки"
[ -f "$SRC" ] || abort "! Нет файла $F"
mkdir -p "${DST%/*}"
rm -f "$DST"
cp "$SRC" "$DST" || abort "! Не удалось скопировать (мало места?)"
M1=$(md5sum "$SRC" | cut -d' ' -f1)
M2=$(md5sum "$DST" | cut -d' ' -f1)
chown 1023:1023 "$DST" 2>/dev/null; chmod 0664 "$DST" 2>/dev/null
chcon u:object_r:media_rw_data_file:s0 "$DST" 2>/dev/null
[ "$M1" = "$M2" ] || { rm -f "$DST"; abort "! Копия не совпала с оригиналом, файл удалён"; }
ui_print "  Готово: Загрузки/${F##*/} - пришли его"
ui_print "  размер $(stat -c %s "$DST" 2>/dev/null) байт, md5 $M2"
ui_print " "
ui_print "  Ниже будет «ошибка установки» - так задумано:"
ui_print "  модуль не ставится, файл уже скопирован."
sleep 2
abort "  (модуль не устанавливается)"
