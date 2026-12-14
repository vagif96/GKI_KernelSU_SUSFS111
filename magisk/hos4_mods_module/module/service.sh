#!/system/bin/sh
MODDIR=${0%/*}
. "$MODDIR/common.sh"
(
  until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
  rm -f "$MODDIR/booting" "$MODDIR/fails"
  log "boot completed"
) &
