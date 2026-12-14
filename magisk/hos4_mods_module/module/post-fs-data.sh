#!/system/bin/sh
# early in boot, before apps start: put our files over the stock ones (bind mount, partitions untouched)
MODDIR=${0%/*}
. "$MODDIR/common.sh"
[ -f "$LOG" ] && mv -f "$LOG" "$MODDIR/log.prev.txt"
# safety: two boots in a row that never finished -> stop applying until reinstall
if [ -f "$MODDIR/booting" ]; then
  n=$(( $(cat "$MODDIR/fails" 2>/dev/null || echo 0) + 1 )); echo $n > "$MODDIR/fails"
  [ $n -ge 2 ] && touch "$MODDIR/disabled"
else
  rm -f "$MODDIR/fails"
fi
if [ -f "$MODDIR/disabled" ]; then log "previous boots did not finish - mods NOT applied (reinstall the module to try again)"; rm -f "$MODDIR/booting"; exit 0; fi
touch "$MODDIR/booting"
lines | while IFS='|' read -r name tgt smd5 ssize mmd5 file hide; do
  src="$MODDIR/$file"
  if is_mod "$tgt" "$src" "$mmd5" "$ssize"; then log "$name: already active"; continue; fi
  if ! is_stock "$tgt" "$smd5" "$ssize"; then log "$name: firmware file is different ($(size "$tgt") B) - skipped"; continue; fi
  c=$(ctx "$tgt"); chown 0:0 "$src"; chmod 0644 "$src"; [ -n "$c" ] && chcon "$c" "$src"
  if mount --bind "$src" "$tgt"; then log "$name: ok ($c)"; else log "$name: bind FAILED"; continue; fi
  if [ -n "$hide" ] && [ -d "$hide" ]; then
    e="$MODDIR/empty/$name"; mkdir -p "$e"; c2=$(ctx "$hide"); [ -n "$c2" ] && chcon "$c2" "$e"
    mount --bind "$e" "$hide" && log "$name: stock oat hidden" || log "$name: oat hide FAILED"
  fi
done
for kv in $PROPS; do
  k=${kv%%=*}; v=${kv#*=}
  [ "$(getprop "$k")" = "$v" ] || resetprop "$k" "$v" 2>/dev/null || setprop "$k" "$v"
  log "prop $k=$(getprop "$k")"
done
# first boot with the module: drop cached parse/compile results of the replaced apps (once)
if [ ! -f "$MODDIR/caches_cleared" ]; then
  rm -rf /data/system/package_cache/*
  for p in system_ext@priv-app@Settings@ system_ext@app@PowerKeeper@ product@priv-app@MISettings@ product@app@MIUISystemUIPlugin@; do
    rm -f /data/dalvik-cache/arm64/${p}* 2>/dev/null
  done
  touch "$MODDIR/caches_cleared"; log "package cache + dalvik cache of 4 apps cleared (one time)"
fi
