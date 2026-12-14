#!/system/bin/sh
MODDIR=${0%/*}
[ -f "$MODDIR/run.sh" ] || MODDIR=/data/adb/modules/hos_check
MODDIR="$MODDIR" sh "$MODDIR/run.sh"
