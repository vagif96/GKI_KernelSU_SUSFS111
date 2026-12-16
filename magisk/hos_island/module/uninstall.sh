#!/system/bin/sh
# module removed: put the saved old plugin back into /product
MODDIR=${0%/*}
. "$MODDIR/common.sh"
restore_orig; r=$?
log "uninstall: restore old plugin, code $r"
