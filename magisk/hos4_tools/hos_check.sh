#!/system/bin/sh
# After a firmware update: are our mods still on the phone?
# Run:  adb push hos_check.sh /sdcard/   then   adb shell "su -c 'sh /sdcard/hos_check.sh'"
# Result is printed and saved to /sdcard/hos_check.txt (or $OUT)
# On the phone without a PC: install hos_check_KSU.zip in the root manager -> "Action" button.
export PATH=/system/bin:/system/xbin:/vendor/bin:$PATH
OUT=${OUT:-/sdcard/hos_check.txt}

chk() { # name path mod_md5 [stock_md5 ...]
  n=$1; p=$2; mod=$3; shift 3
  s=$(md5sum "$p" 2>/dev/null | cut -d' ' -f1)
  if [ -z "$s" ]; then r="NO FILE"
  elif [ "$s" = "$mod" ]; then r="MOD ok"
  else
    r="CHANGED $s"
    for st in "$@"; do [ "$s" = "$st" ] && r="STOCK (mod lost) $s"; done
  fi
  printf '%-10s %s\n' "$n:" "$r"
}

{
echo "== hos_check $(date '+%Y-%m-%d %H:%M')"
echo "build:   $(getprop ro.build.display.id) / $(getprop ro.build.version.incremental) / $(getprop ro.build.id)"
echo "device:  $(getprop ro.product.device) mod_device=$(getprop ro.product.mod_device)"
echo "slot:    $(getprop ro.boot.slot_suffix)   kernel: $(uname -r)"
getprop | grep -i -e roos | head -5
echo "-- partitions"
for m in / /system_ext /product /vendor /odm /mi_ext; do
  l=$(awk -v m="$m" '$2==m {print $3, substr($4,1,2); exit}' /proc/mounts)
  printf '%-12s %s\n' "$m" "$l"
done
df /system_ext /product 2>/dev/null | tail -n +2
echo "-- mods (MOD ok / STOCK (mod lost) / CHANGED = new file from the update)"
chk Settings /system_ext/priv-app/Settings/Settings.apk 7bd0237c34c5375ef8b390465d09f662 9380569b16594145221a1b31264b0a07
chk PowerKeep /system_ext/app/PowerKeeper/PowerKeeper.apk 95e85998a4cd2c4bfa05e7bae6781854 b3c8cdeed7525a45fb7991ce847b756d
chk MISettings /product/priv-app/MISettings/MISettings.apk 107448df7ffadd9e6b9e1cab84882c12 6861633d8628a45f492ff35430e84c76
chk PowerMenu /product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk 661f510b60c5735cf2b9962e05c3df4f 911dd461e675d81d2f7d4f5953585f3e
chk popsicle /product/etc/device_features/popsicle.xml 535d757b38a5a3760f0d117f9efc94e7 d3fb79c4947384e07d8d577507f55a91
chk buildprop /product/etc/build.prop 3d6458b9e7da5eec067446fcdfdd82ba df41806eaf77c8f5fd3222e1cde945b5
chk audio /odm/etc/audio_policy_engine_stream_volumes_mi.xml f8ef355ae45dd74e3904a90ffb3d18b2 5828292ff6c33c9976a5fde13e3081da
chk camera /odm/etc/camera/popsicle/bokehsettings.json 81b4eb8586912013be1e05b6fd95bb14 034b458b0a7b3d59aaafc65dbc54023d
echo "-- app versions"
for pk in com.android.settings com.miui.powerkeeper com.xiaomi.misettings miui.systemui.plugin com.android.camera; do
  v=$(dumpsys package "$pk" 2>/dev/null | grep -m2 -e versionName -e 'versionCode=' | tr -s ' \n' ' ')
  c=$(dumpsys package "$pk" 2>/dev/null | grep -m1 'codePath=' | tr -d ' ')
  u=$(dumpsys package "$pk" 2>/dev/null | grep -m1 -c UPDATED_SYSTEM_APP)
  [ "$u" = "1" ] && u=" DATA-UPDATE (overrides the system file)" || u=""
  echo "$pk:$v $c$u"
done
echo "-- app dirs"
for d in /system_ext/priv-app/Settings /system_ext/app/PowerKeeper /product/priv-app/MISettings /product/app/MIUISystemUIPlugin; do
  echo "[$d]"; ls -laR "$d" 2>&1 | grep -v -e '^total' -e '^$' | cut -c1-140
done
echo "-- extra"
echo "PK oat dir: $(ls -d /system_ext/app/PowerKeeper/oat 2>/dev/null || echo none)"
echo "symlinks in system_ext: $(find /system_ext -type l 2>/dev/null | wc -l) (ours: 49)"
echo "MiSight: $(find /system_ext /product -maxdepth 3 -iname '*misight*' 2>/dev/null | tr '\n' ' ')"
h=$(find /system_ext -maxdepth 3 -iname '*helper*.apk' 2>/dev/null | head -1)
[ -n "$h" ] && echo "toolbox: $h $(md5sum "$h" | cut -c1-8)"
echo "camera mask 14 on $(dumpsys media.camera 2>/dev/null | grep -A1 stylizationTypeMask | grep -c '\[14 \]') cams, mask 6 on $(dumpsys media.camera 2>/dev/null | grep -A1 stylizationTypeMask | grep -c '\[6 \]')"
echo "modules: $(ls /data/adb/modules 2>/dev/null | tr '\n' ' ')"
} 2>&1 | tee "$OUT"
