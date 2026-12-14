#!/system/bin/sh
MODDIR=${0%/*}
[ -f "$MODDIR/status.sh" ] || MODDIR=/data/adb/modules/hos4_mods
echo "== Состояние модов"
MODDIR="$MODDIR" sh "$MODDIR/status.sh"
echo ""
echo "== Журнал последней загрузки"
cat "$MODDIR/log.txt" 2>/dev/null || echo "(пусто — модуль ещё не загружался)"
