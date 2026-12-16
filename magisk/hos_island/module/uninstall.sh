#!/system/bin/sh
# module removed: put the saved old plugin back (seen by Android after a full reboot)
MODDIR=${0%/*}
. "$MODDIR/common.sh"
restore_orig; r=$?
log "uninstall: restore old plugin, code $r"
# status bar icons overlay (made by the menu): Android drops it when its file is gone
rm -f /data/resource-cache/*hos_sbl* 2>/dev/null
