#!/system/bin/sh
MODDIR=${0%/*}
[ -f "$MODDIR/run.sh" ] || MODDIR=/data/adb/modules/hos_island
sh "$MODDIR/run.sh"
