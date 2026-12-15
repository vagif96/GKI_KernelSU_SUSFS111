# shared by service.sh and action.sh
KEY=key_fast_charge_enabled
LOG="$MODDIR/boost.log"
PIDF="$MODDIR/.pid"

log() {
  echo "$(date '+%m-%d %H:%M:%S') $*" >> "$LOG"
  n=$(wc -l < "$LOG" 2>/dev/null)
  if [ "${n:-0}" -gt 400 ]; then tail -n 200 "$LOG" > "$LOG.t" && mv -f "$LOG.t" "$LOG"; fi
}

getk() { settings get secure $KEY 2>/dev/null; }

# set the key to 1 if it is not 1; $1 = why (goes to the log)
ensure() {
  v=$(getk)
  [ "$v" = "1" ] && return 0
  settings put secure $KEY 1 >/dev/null 2>&1
  log "$1: $KEY '$v' -> 1 (now '$(getk)')"
}

# charger sources (everything with an "online" node except the battery itself)
PS=${HOS_PS:-/sys/class/power_supply}
NODES=""
for f in "$PS"/*/online; do
  case "$f" in */battery/*|*/bms/*|"$PS/*/online") continue ;; esac
  NODES="$NODES $f"
done

plugged() {
  for f in $NODES; do
    o=0; read -r o 2>/dev/null < "$f"
    [ "$o" = "1" ] && return 0
  done
  st=""; read -r st 2>/dev/null < "$PS/battery/status"
  [ "$st" = "Charging" ] && return 0
  return 1
}
