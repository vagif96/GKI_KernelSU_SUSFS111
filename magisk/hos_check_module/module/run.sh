#!/system/bin/sh
# Runs the mod check and saves the report to internal storage Download/hos_check.txt
MODDIR=${MODDIR:-${0%/*}}
[ -f "$MODDIR/hos_check.sh" ] || MODDIR=/data/adb/modules/hos_check
D=/data/media/0/Download
mkdir -p "$D"
F="$D/hos_check.txt"
OUT="$F" sh "$MODDIR/hos_check.sh"
chown 1023:1023 "$F" 2>/dev/null
chmod 0664 "$F" 2>/dev/null
chcon u:object_r:media_rw_data_file:s0 "$F" 2>/dev/null
echo ""
echo "Отчёт сохранён: Download/hos_check.txt"
