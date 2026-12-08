#!/system/bin/sh
# after boot: if the bind was removed (or never made), make it again and restart the camera HAL once
MODDIR=${0%/*}
. "$MODDIR/common.sh"
(
  until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
  sleep 5
  c=$(cur)
  if [ "$c" = "$NEW" ]; then log "boot: active"; exit 0; fi
  if [ "$c" != "$ORIG" ]; then log "boot: unknown file ($c) - nothing done"; exit 0; fi
  bind service
  [ "$(cur)" = "$NEW" ] || exit 0
  pkill -f camera.provider && log "camera HAL restarted" || log "camera HAL process not found"
) &
