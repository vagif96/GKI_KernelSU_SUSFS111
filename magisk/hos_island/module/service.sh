#!/system/bin/sh
# after boot: log which plugin is in use; watchdog - if SystemUI keeps crashing (3 restarts by
# itself in 3 minutes), put the saved old plugin back into /product and restart SystemUI
MODDIR=${0%/*}
. "$MODDIR/common.sh"
(
  until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
  [ -f "$LOG" ] && mv -f "$LOG" "$MODDIR/log_prev.txt"
  rm -f "$MODDIR/tuned_pid"
  sleep 10
  c=$(md5 "$T")
  sui_loaded && s=yes || s=no
  log "boot: /product plugin $c, SystemUI loaded it: $s, lift $(settings get system $K | sed "s/null/6/") dp"
  [ "$c" = "$NEW" ] || exit 0
  [ -f "$MODDIR/crashed" ] && exit 0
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
      restore_orig; r=$?
      log "SystemUI crashed 3 times - old plugin put back (code $r)"
      kill "$(pidof com.android.systemui)" 2>/dev/null
      break
    fi
  done
) &
