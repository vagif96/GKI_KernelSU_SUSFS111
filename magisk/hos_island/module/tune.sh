#!/system/bin/sh
# Settings backend for the WebUI menu and the Action button.
#  island lift: Settings.System hos_island_offset (dp), read by plugin v2 at every island layout
#  icons lift : fabricated overlay on SystemUI, dimen status_bar_padding_bottom = 2 x lift dp
#               (status bar contents are centred vertically, so they rise by the lift).
#               "cmd overlay fabricate" cannot make a dimen (Android 16/17 take only integer
#               types 16..31 there), so frro.jar registers it through the overlay service
#               (app_process as root); enable/disable is plain "cmd overlay". Owner "android",
#               not com.android.shell: shell-owned fabricated overlays are wiped at every boot.
#               Value kept in hos_statusbar_offset. SystemUI applies the padding after a restart.
# usage: tune.sh status | set <island_dp> <icons_dp> | restart | boot
MODDIR=${0%/*}
[ -f "$MODDIR/common.sh" ] || MODDIR=/data/adb/modules/hos_island
. "$MODDIR/common.sh"
SK=hos_statusbar_offset
OV=hos_sbl
OWN=android
OVID=$OWN:$OV
OLDID=com.android.shell:$OV
RES=com.android.systemui:dimen/status_bar_padding_bottom
MAX=20
num() { case "$1" in ''|*[!0-9]*) echo "$2" ;; *) echo "$1" ;; esac; }
island() { num "$(settings get system $K 2>/dev/null)" 6; }
icons() { num "$(settings get system $SK 2>/dev/null)" 0; }
ov_on() { cmd overlay list com.android.systemui 2>/dev/null | grep -qF "[x] $OVID"; }
# app_process needs the boot classpath; a root shell started from an app may not carry it
env_fix() {
  [ -n "$BOOTCLASSPATH" ] && return 0
  z=$(pidof zygote64 2>/dev/null || pidof zygote 2>/dev/null); z=${z%% *}
  [ -n "$z" ] && [ -r "/proc/$z/environ" ] || return 0
  for kv in $(tr '\0' '\n' < "/proc/$z/environ" | grep -E '^(BOOTCLASSPATH|DEX2OATBOOTCLASSPATH|SYSTEMSERVERCLASSPATH|ANDROID_[A-Z_]+)='); do
    export "$kv"
  done
}
frro() {
  env_fix
  CLASSPATH="$MODDIR/frro.jar" /system/bin/app_process /system/bin hos.Frro "$@" 2>&1
}
set_icons() {
  if [ "$1" -gt 0 ]; then
    [ -f "$MODDIR/frro.jar" ] || { ERR="frro.jar missing"; return 1; }
    # an overlay left by v6.2 (owner shell) would stack on top - remove it
    cmd overlay list com.android.systemui 2>/dev/null | grep -qF " $OLDID" && frro del com.android.shell $OV com.android.systemui >/dev/null
    out=$(frro set $OWN $OV com.android.systemui $RES $(( $1 * 2 )))
    echo "$out" | grep -q '^ok' || { ERR="register: $(echo "$out" | grep -m1 '^error' || echo "$out" | tail -n 3)"; return 1; }
    out=$(cmd overlay enable --user 0 $OVID 2>&1) || { ERR="enable: $out"; return 1; }
    ov_on || { ERR="not enabled: $(cmd overlay list com.android.systemui 2>&1 | grep -F "$OV")"; return 1; }
  else
    cmd overlay disable --user 0 $OVID >/dev/null 2>&1
    cmd overlay disable --user 0 $OLDID >/dev/null 2>&1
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
restart_sui() {
    p=$(pidof com.android.systemui)
    [ -n "$p" ] && kill "$p"
    n=0; q=""
    while [ $n -lt 20 ]; do sleep 1; n=$((n + 1)); q=$(pidof com.android.systemui); [ -n "$q" ] && [ "$q" != "$p" ] && break; done
    n=0; l=""
    while [ $n -lt 10 ]; do sleep 1; n=$((n + 1)); l=$(calc "$q"); [ -n "$l" ] && break; done
    echo "pid=$q"; echo "calc=$l"
}

case "$1" in
  status)
    ov_on && o=on || o=off
    echo "island=$(island)"; echo "icons=$(icons)"; echo "overlay=$o"; echo "plugin=$(plugin_state)"
    echo "calc=$(calc)" ;;
  set)
    i=$(num "$2" x); c=$(num "$3" x)
    { [ "$i" = x ] || [ "$c" = x ] || [ "$i" -gt $MAX ] || [ "$c" -gt $MAX ]; } && { echo "error=bad value"; exit 1; }
    settings put system $K "$i"
    # icons: touch the overlay only when something changes (re-registering reloads SystemUI resources)
    if [ "$c" -gt 0 ] && [ "$c" = "$(icons)" ] && ov_on; then :
    elif [ "$c" = 0 ] && ! ov_on; then settings put system $SK 0
    else set_icons "$c" || { echo "error=overlay"; echo "detail=$(echo "$ERR" | tr '\n' ' ' | cut -c1-300)"; log "menu: icons overlay failed: $ERR"; exit 2; }
    fi
    log "menu: island $i dp, icons $c dp"
    echo "island=$i"; echo "icons=$c" ;;
  restart)
    restart_sui ;;
  boot)
    # the overlay normally survives a reboot; put it back if Android dropped it
    c=$(icons)
    if [ "$c" -gt 0 ] && ! ov_on; then
      if set_icons "$c"; then
        log "boot: icons overlay restored ($c dp), SystemUI restart"; restart_sui >/dev/null
      else log "boot: icons overlay failed: $ERR"; fi
    fi ;;
  *) echo "usage: tune.sh status | set <island_dp> <icons_dp> | restart | boot"; exit 1 ;;
esac
