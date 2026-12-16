#!/system/bin/sh
# after boot: report which plugin Android uses; watchdog - if SystemUI keeps crashing
# with plugin v2 (3 restarts in 3 minutes), take the bind off and stop applying it
MODDIR=${0%/*}
. "$MODDIR/common.sh"
(
  until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
  rm -f "$MODDIR/boot_try"
  [ -f "$MODDIR/bound" ] || exit 0
  P=$(pm path miui.systemui.plugin 2>/dev/null | head -n 1 | sed 's/^package://')
  log "Android uses: $P ($(md5 "$P"))"
  case "$P" in /data/*) log "WARNING: a plugin update in /data hides /product - island v2 is not active" ;; esac
  p0=$(pidof com.android.systemui); n=0; t=0
  while [ $t -lt 180 ]; do
    sleep 3; t=$((t + 3))
    p=$(pidof com.android.systemui)
    [ -z "$p" ] && continue
    [ "$p" = "$p0" ] && continue
    tp=$(cat "$MODDIR/tuned_pid" 2>/dev/null)
    if [ "$tp" = tuning ] || [ "$p" = "$tp" ]; then p0=$p; continue; fi
    n=$((n + 1)); p0=$p; log "SystemUI restarted by itself ($n)"
    if [ $n -ge 3 ]; then
      touch "$MODDIR/crashed"
      umount -l "$T" 2>/dev/null
      log "SystemUI crashed 3 times - plugin v2 taken off, old plugin back (reinstall the module to retry)"
      kill "$p" 2>/dev/null
      break
    fi
  done
) &
