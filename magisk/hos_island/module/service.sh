#!/system/bin/sh
# after boot: log which plugin is in use; watchdog - if SystemUI really crashes 2 times in
# 3 minutes (Android crash log), put the saved old plugin back and do a full reboot
# (the MIUI overlay over /product/app only picks up the replaced file after a reboot)
MODDIR=${0%/*}
. "$MODDIR/common.sh"
(
  until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
  [ -f "$LOG" ] && mv -f "$LOG" "$MODDIR/log_prev.txt"
  rm -f "$MODDIR/tuned_pid"
  sleep 10
  c=$(md5 "$T")
  sui_loaded && s=yes || s=no
  sh "$MODDIR/tune.sh" boot
  log "boot: plugin $c (links $(stat -c %h "$T" 2>/dev/null)), SystemUI loaded it: $s, lift $(settings get system $K | sed "s/null/6/") dp, uptime $(cut -d. -f1 /proc/uptime) s"
  [ "$c" = "$NEW" ] || exit 0
  [ -f "$MODDIR/crashed" ] && exit 0
  c0=$(sui_crashes); p0=$(pidof com.android.systemui); t=0
  while [ $t -lt 180 ]; do
    sleep 3; t=$((t + 3))
    p=$(pidof com.android.systemui)
    [ -n "$p" ] && [ "$p" != "$p0" ] && { log "SystemUI pid $p0 -> $p"; p0=$p; }
    n=$(( $(sui_crashes) - c0 ))
    if [ $n -ge 2 ]; then
      touch "$MODDIR/crashed"
      save_crash "boot: SystemUI crashed $n times with plugin v2"
      restore_orig; r=$?
      log "SystemUI crashed $n times (crash log) - old plugin put back (code $r)"
      if [ $r = 0 ]; then log "full reboot"; full_reboot; fi
      break
    fi
  done
) &
