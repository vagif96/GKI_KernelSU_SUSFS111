#!/system/bin/sh
# Boost charging (key_fast_charge_enabled=1) kept on by a root background loop,
# so it no longer depends on the toolbox process being alive.
MODDIR=${0%/*}
. "$MODDIR/common.sh"
(
  until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
  sleep 5
  log "start (charger nodes:$NODES)"
  ensure boot
  if plugged; then prev=1; else prev=0; fi
  t=0
  while :; do
    # module switched off (or marked for removal) in the root manager: do nothing
    if [ -f "$MODDIR/disable" ] || [ -f "$MODDIR/remove" ]; then sleep 10; continue; fi
    if plugged; then now=1; else now=0; fi
    if [ "$now" != "$prev" ]; then
      prev=$now; t=0
      if [ "$now" = "1" ]; then
        # plugged in: set at once, then watch closely for a reset by the system
        ensure plug
        for s in 1 2 3 4 10; do sleep $s; t=$((t + s)); ensure "plug +${t}s"; done
      else
        # unplugged: the system may switch boost off here; have it on before the next plug
        sleep 2; ensure unplug
        sleep 5; ensure "unplug +7s"
      fi
      t=0
      continue
    fi
    sleep 2; t=$((t + 2))
    if [ "$now" = "1" ] && [ $t -ge 20 ]; then ensure charging; t=0; fi
    if [ "$now" = "0" ] && [ $t -ge 300 ]; then ensure idle; t=0; fi
  done
) &
echo $! > "$PIDF"
