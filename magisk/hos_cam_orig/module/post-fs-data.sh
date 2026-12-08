#!/system/bin/sh
# before the camera HAL starts: put the file with mask 14 over the original
MODDIR=${0%/*}
. "$MODDIR/common.sh"
: > "$LOG"
c=$(cur)
if [ "$c" = "$NEW" ]; then log "already active"; exit 0; fi
if [ "$c" != "$ORIG" ]; then log "unknown bokehsettings.json ($c) - not touched"; exit 0; fi
bind post-fs-data
