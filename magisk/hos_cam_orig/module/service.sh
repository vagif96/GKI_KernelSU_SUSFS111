#!/system/bin/sh
# after boot: make sure the camera service really reports mask 14;
# if it still reports 6, restart the camera HAL once and reload the camera app
MODDIR=${0%/*}
. "$MODDIR/common.sh"
(
  until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
  sleep 8
  [ "$(cur)" = "$ORIG" ] && bind service
  c=$(cur)
  if [ "$c" != "$NEW" ]; then log "boot: file not replaced ($c) - nothing done"; exit 0; fi
  n6=$(masks 6)
  if [ "$n6" = "0" ]; then log "boot: active, mask 14 on $(masks 14) cameras"; exit 0; fi
  log "boot: camera still reports mask 6 on $n6 cameras - restarting camera HAL"
  pkill -f camera.provider
  i=0
  while [ $i -lt 40 ]; do
    sleep 2; i=$((i + 2))
    [ "$(masks 6)" = "0" ] && [ "$(masks 14)" != "0" ] && break
  done
  am force-stop com.android.camera
  log "after restart (${i}s): mask 14 on $(masks 14), mask 6 on $(masks 6) cameras; camera app reloaded"
) &
