#!/system/bin/sh
MODDIR=${0%/*}
[ -f "$MODDIR/run.sh" ] || MODDIR=/data/adb/modules/hos_find
sh "$MODDIR/run.sh"
