#!/system/bin/sh
# module removed: put the saved old plugin back (seen by Android after a full reboot)
MODDIR=${0%/*}
. "$MODDIR/common.sh"
restore_orig; r=$?
log "uninstall: restore old plugin, code $r"
