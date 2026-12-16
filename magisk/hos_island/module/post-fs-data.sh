#!/system/bin/sh
# early in boot (before Android scans apps): put plugin v2 over the one in /product (bind, /product is not changed)
MODDIR=${0%/*}
. "$MODDIR/common.sh"
[ -f "$LOG" ] && mv -f "$LOG" "$MODDIR/log_prev.txt"
rm -f "$MODDIR/bound" "$MODDIR/tuned_pid"
n=$(cat "$MODDIR/boot_try" 2>/dev/null); case "$n" in ''|*[!0-9]*) n=0 ;; esac
if [ "$n" -ge 2 ]; then log "2 boots in a row did not finish - plugin NOT applied (reinstall the module to retry)"; exit 0; fi
echo $((n + 1)) > "$MODDIR/boot_try"
if [ -f "$MODDIR/crashed" ]; then log "SystemUI crashed with plugin v2 before - NOT applied (reinstall the module to retry)"; exit 0; fi
if [ "$(md5 "$S")" != "$NEW" ]; then log "module file damaged - reinstall the module"; exit 0; fi
c=$(md5 "$T")
if [ "$c" = "$NEW" ]; then log "plugin v2 already in /product - bind not needed"; exit 0; fi
case " $OK " in *" $c "*) ;; *) log "unknown plugin in /product ($c) - not touched"; exit 0 ;; esac
ctx=$(ctx_of "$T")
chown 0:0 "$S"; chmod 0644 "$S"; chcon "$ctx" "$S" 2>/dev/null || /system/bin/chcon "$ctx" "$S" 2>/dev/null
if mount --bind "$S" "$T" && [ "$(md5 "$T")" = "$NEW" ]; then
  echo "$c" > "$MODDIR/bound"; log "bind ok: plugin v2 over $c (ctx $ctx)"
else
  log "bind FAILED - stock plugin stays"
fi
