#!/system/bin/sh
# Settings backend for the WebUI menu and the Action button.
#  island lift: Settings.System hos_island_offset (dp), read by plugin v2 at every island layout
#  icons lift : fabricated overlay on SystemUI, dimen status_bar_padding_bottom = 2 x lift dp
#               (status bar contents are centred vertically, so they rise by the lift);
#               applied by Android at once, no SystemUI restart; value kept in hos_statusbar_offset
# usage: tune.sh status | set <island_dp> <icons_dp> | restart | boot
MODDIR=${0%/*}
[ -f "$MODDIR/common.sh" ] || MODDIR=/data/adb/modules/hos_island
. "$MODDIR/common.sh"
SK=hos_statusbar_offset
OV=hos_sbl
OVID=com.android.shell:$OV
MAX=20
num() { case "$1" in ''|*[!0-9]*) echo "$2" ;; *) echo "$1" ;; esac; }
island() { num "$(settings get system $K 2>/dev/null)" 6; }
icons() { num "$(settings get system $SK 2>/dev/null)" 0; }
ov_on() { cmd overlay list com.android.systemui 2>/dev/null | grep -qF "[x] $OVID"; }
# (Android 16: "fabricate" has no --user option, it always works for the system user)
set_icons() {
  if [ "$1" -gt 0 ]; then
    v=$(printf '0x%x' $(( ($1 * 2) << 8 | 1 )))
    out=$(cmd overlay fabricate --target com.android.systemui --name $OV \
      com.android.systemui:dimen/status_bar_padding_bottom 0x05 $v 2>&1) || { ERR="fabricate: $out"; return 1; }
    out=$(cmd overlay enable --user 0 $OVID 2>&1) || { ERR="enable: $out"; return 1; }
    ov_on || { ERR="not enabled: $(cmd overlay list com.android.systemui 2>&1 | grep -F "$OV")"; return 1; }
  else
    cmd overlay disable --user 0 $OVID >/dev/null 2>&1
  fi
  settings put system $SK "$1"
}
plugin_state() {
  if stale; then echo stale
  elif [ "$(md5 "$T")" = "$NEW" ]; then sui_loaded && echo on || echo notloaded
  elif [ -f "$MODDIR/crashed" ]; then echo crashed
  else echo off; fi
}
calc() { logcat -d ${1:+--pid=$1} -s HosIsland:I 2>/dev/null | grep 'top ' | tail -n 1 | sed 's/.*HosIsland: //'; }

case "$1" in
  status)
    ov_on && o=on || o=off
    echo "island=$(island)"; echo "icons=$(icons)"; echo "overlay=$o"; echo "plugin=$(plugin_state)"
    echo "calc=$(calc)" ;;
  set)
    i=$(num "$2" x); c=$(num "$3" x)
    { [ "$i" = x ] || [ "$c" = x ] || [ "$i" -gt $MAX ] || [ "$c" -gt $MAX ]; } && { echo "error=bad value"; exit 1; }
    settings put system $K "$i"
    set_icons "$c" || { echo "error=overlay"; echo "detail=$(echo "$ERR" | tr '\n' ' ' | cut -c1-300)"; log "menu: icons overlay failed: $ERR"; exit 2; }
    log "menu: island $i dp, icons $c dp"
    echo "island=$i"; echo "icons=$c" ;;
  restart)
    p=$(pidof com.android.systemui)
    [ -n "$p" ] && kill "$p"
    n=0; q=""
    while [ $n -lt 20 ]; do sleep 1; n=$((n + 1)); q=$(pidof com.android.systemui); [ -n "$q" ] && [ "$q" != "$p" ] && break; done
    n=0; l=""
    while [ $n -lt 10 ]; do sleep 1; n=$((n + 1)); l=$(calc "$q"); [ -n "$l" ] && break; done
    echo "pid=$q"; echo "calc=$l" ;;
  boot)
    # the overlay normally survives a reboot; put it back if Android dropped it
    c=$(icons)
    if [ "$c" -gt 0 ] && ! ov_on; then
      if set_icons "$c"; then log "boot: icons overlay restored ($c dp)"; else log "boot: icons overlay failed: $ERR"; fi
    fi ;;
  *) echo "usage: tune.sh status | set <island_dp> <icons_dp> | restart | boot"; exit 1 ;;
esac
