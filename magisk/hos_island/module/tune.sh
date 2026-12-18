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
#  burn-in shift: SystemUI (OLED) moves the status bar and the island 4 px every minute
#               (left, up, right, down). Plugin v3 ignores it for the island unless
#               Settings.System hos_island_burn = 1 (read at every shift, no restart needed).
# usage: tune.sh status | set <island_dp> <icons_dp> [burn 0|1] | restart | boot | hist [n] | report
MODDIR=${0%/*}
[ -f "$MODDIR/common.sh" ] || MODDIR=/data/adb/modules/hos_island
. "$MODDIR/common.sh"
SK=hos_statusbar_offset
BK=hos_island_burn
OV=hos_sbl
OWN=android
OVID=$OWN:$OV
OLDID=com.android.shell:$OV
RES=com.android.systemui:dimen/status_bar_padding_bottom
MAX=20
num() { case "$1" in ''|*[!0-9]*) echo "$2" ;; *) echo "$1" ;; esac; }
island() { num "$(settings get system $K 2>/dev/null)" 6; }
icons() { num "$(settings get system $SK 2>/dev/null)" 0; }
burn() { [ "$(settings get system $BK 2>/dev/null)" = 1 ] && echo 1 || echo 0; }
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
  elif [ "$(md5 "$T")" = "$V2" ]; then echo v2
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
    echo "burn=$(burn)"
    # time of the last minute shift the plugin ignored (proof that v3 is at work)
    echo "burnskip=$(logcat -d -v time -s HosIsland:I 2>/dev/null | grep 'burn-in shift' | tail -n 1 | awk '{print $2}' | cut -d. -f1)"
    echo "calc=$(calc)" ;;
  set)
    i=$(num "$2" x); c=$(num "$3" x); b=$(num "$4" "$(burn)")
    { [ "$i" = x ] || [ "$c" = x ] || [ "$i" -gt $MAX ] || [ "$c" -gt $MAX ] || [ "$b" -gt 1 ]; } && { echo "error=bad value"; exit 1; }
    settings put system $K "$i"
    settings put system $BK "$b"
    # icons: touch the overlay only when something changes (re-registering reloads SystemUI resources)
    if [ "$c" -gt 0 ] && [ "$c" = "$(icons)" ] && ov_on; then :
    elif [ "$c" = 0 ] && ! ov_on; then settings put system $SK 0
    else set_icons "$c" || { echo "error=overlay"; echo "detail=$(echo "$ERR" | tr '\n' ' ' | cut -c1-300)"; log "menu: icons overlay failed: $ERR"; exit 2; }
    fi
    log "menu: island $i dp, icons $c dp, burn-in shift $b"
    echo "island=$i"; echo "icons=$c"; echo "burn=$b" ;;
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
  hist)
    # recent island calculations (one line each time the plugin positions the island)
    logcat -d -v time -s HosIsland:I 2>/dev/null | grep 'top ' | tail -n "$(num "$2" 8)" ;;
  report)
    # snapshot for "the island dropped by itself": which plugin file is loaded, island windows,
    # island log lines with times (logcat keeps roughly the last hour)
    R=$DL/hos_island_log.txt
    p=$(pidof com.android.systemui)
    {
      echo "== $(date) uptime $(cut -d' ' -f1 /proc/uptime) s, build $(getprop ro.build.version.incremental)"
      echo "island=$(island) icons=$(icons) burn=$(burn) plugin=$(plugin_state) overlay=$(ov_on && echo on || echo off)"
      echo "wm: $(wm size | tr '\n' ' ') $(wm density | tr '\n' ' ')"
      echo "== plugin package"; pm path miui.systemui.plugin 2>&1
      dumpsys package miui.systemui.plugin 2>/dev/null | grep -E 'versionCode|codePath=|lastUpdateTime|firstInstallTime' | sort -u
      echo "== SystemUI pid $p, plugin files mapped"
      [ -n "$p" ] && grep -iE 'SystemUIPlugin|systemui\.plugin' /proc/$p/maps 2>/dev/null | awk '{print $5, $6, $7}' | sort -u
      echo "== /product plugin"; md5 "$T"; stat -c '%i links %h %y' "$T" 2>/dev/null
      echo "== island windows"
      dumpsys window windows 2>/dev/null | grep -i -A45 'Window{[^}]*island' | grep -E 'Window\{|mFrame|frame=|mAttrs=|mHasSurface|isVisible|mViewVisibility' | head -n 60
      echo "== HosIsland (each island positioning)"; logcat -d -v time -s HosIsland:I 2>/dev/null | tail -n 300
      echo "== island log"; logcat -d -v time 2>/dev/null | grep -i 'island' | grep -v 'HosIsland' | tail -n 2000
      echo "== SystemUI starts/deaths"; logcat -d -v time -b main,system 2>/dev/null | grep -E 'Start proc [0-9]+:com\.android\.systemui|Process com\.android\.systemui .*(died|has died)|Killing [0-9]+:com\.android\.systemui' | tail -n 20
      echo "== crash"; logcat -d -b crash -v time 2>/dev/null | tail -n 80
      echo "== module log"; tail -n 30 "$LOG" 2>/dev/null
    } > "$R" 2>&1
    chown 1023:1023 "$R" 2>/dev/null; chmod 0664 "$R"; chcon u:object_r:media_rw_data_file:s0 "$R" 2>/dev/null
    log "report saved ($(wc -c < "$R") bytes)"
    echo "file=hos_island_log.txt"; echo "size=$(wc -c < "$R")" ;;
  *) echo "usage: tune.sh status | set <island_dp> <icons_dp> [burn 0|1] | restart | boot | hist [n] | report"; exit 1 ;;
esac
