#!/system/bin/sh
# early in boot: put the file with mask 14 over the original;
# if the camera HAL is already running, restart it so it reads the new file
MODDIR=${0%/*}
. "$MODDIR/common.sh"
: > "$LOG"
c=$(cur)
if [ "$c" = "$NEW" ]; then log "already active"; exit 0; fi
if [ "$c" != "$ORIG" ]; then log "unknown bokehsettings.json ($c) - not touched"; exit 0; fi
bind post-fs-data
p=$(pgrep -f camera.provider | tr '\n' ' ')
if [ -n "$p" ]; then
  pkill -f camera.provider; log "camera HAL was already running (pid $p) - restarted"
else
  log "camera HAL not started yet"
fi
