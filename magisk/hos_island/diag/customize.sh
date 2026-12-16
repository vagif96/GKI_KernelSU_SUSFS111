# hos_island_diag: runs only at install time, writes a report, then cancels its own install
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
T=/product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
M=/data/adb/modules/hos_island
D=/data/media/0/Download
R=$D/hos_island_report.txt
NEW=73409ee2746a291c3662ba9313d6095c
PAT='HosIsland|calculateBigIslandY|setCutoutY|requestCutoutY|VerifyError|hosLift|miui\.systemui\.plugin|PluginInstance|PluginManager|DynamicIslandWindowView'
LS=/system/bin/ls; [ -x $LS ] || LS=ls
md5() { md5sum "$1" 2>/dev/null | awk '{print $1}'; }
ui_print " "
ui_print "  Диагностика острова (ничего не меняет)"
ui_print " "
p=$(pidof com.android.systemui)
P=$(pm path miui.systemui.plugin 2>/dev/null | head -n 1 | sed 's/^package://')
pm5=$(md5 "$P")
mi=$(stat -c %i "$M/MIUISystemUIPlugin.apk" 2>/dev/null)
{
  echo "== $(date) device=$(getprop ro.product.device) build=$(getprop ro.build.version.incremental)"
  wm size; wm density
  echo "== module dir"; $LS -la "$M" 2>&1; echo "-- log"; cat "$M/log.txt" 2>&1; echo "-- log_prev"; cat "$M/log_prev.txt" 2>&1
  echo "-- modules: $($LS /data/adb/modules | tr '\n' ' ')"; echo "-- modules_update: $($LS /data/adb/modules_update 2>/dev/null | tr '\n' ' ')"
  echo "== plugin: pm path = $P ($pm5)"
  md5sum "$T" "$M/MIUISystemUIPlugin.apk" 2>&1
  stat -c '%i %s %y %n' "$T" "$M/MIUISystemUIPlugin.apk" 2>&1
  $LS -laZR /product/app/MIUISystemUIPlugin 2>&1
  dumpsys package miui.systemui.plugin 2>/dev/null | grep -E 'codePath|resourcePath|versionCode|lastUpdateTime|timeStamp|pkgFlags|privateFlags|sharedUser' | head -n 20
  echo "-- art"; pm art dump miui.systemui.plugin 2>&1 | head -n 30
  echo "== dalvik-cache"; $LS -la /data/dalvik-cache/arm64/ 2>/dev/null | grep -i plugin
  echo "== mountinfo init"; grep -i MIUISystemUIPlugin /proc/1/mountinfo
  echo "== systemui pid $p mountinfo"; grep -i MIUISystemUIPlugin /proc/$p/mountinfo
  echo "== systemui maps (inode path); module apk inode = $mi"; grep -i MIUISystemUIPlugin /proc/$p/maps | awk '{print $5, $6}' | sort -u
  echo "== setting hos_island_offset = $(settings get system hos_island_offset)"
  echo "== logcat (before restart)"; logcat -d 2>/dev/null | grep -E "$PAT" | tail -n 60
  echo "== crash buffer"; logcat -d -b crash 2>/dev/null | tail -n 40
} > "$R" 2>&1
mnt=нет; grep -qi MIUISystemUIPlugin /proc/$p/mountinfo 2>/dev/null && mnt=да
mp=нет; grep -i MIUISystemUIPlugin /proc/$p/maps 2>/dev/null | awk '{print $5}' | grep -qx "$mi" && mp=да
ui_print "- Плагин для Android: $P"
[ "$pm5" = "$NEW" ] && ui_print "  md5 = v2: да" || ui_print "  md5 = v2: НЕТ ($pm5)"
ui_print "- Подмена видна в SystemUI: $mnt"
ui_print "- SystemUI держит файл модуля: $mp"
ui_print "- Подъём: $(settings get system hos_island_offset) dp"
ui_print "- Перезапускаю SystemUI и жду 12 с (панель мигнёт)..."
if [ -n "$p" ]; then
  kill "$p"
  i=0; q=""
  while [ $i -lt 20 ]; do sleep 1; i=$((i + 1)); q=$(pidof com.android.systemui); [ -n "$q" ] && [ "$q" != "$p" ] && break; done
  sleep 12
  {
    echo "== after restart: systemui pid $q"
    echo "-- mountinfo"; grep -i MIUISystemUIPlugin /proc/$q/mountinfo
    echo "-- maps"; grep -i MIUISystemUIPlugin /proc/$q/maps | awk '{print $5, $6}' | sort -u
    echo "-- logcat of new SystemUI"; logcat -d --pid="$q" 2>/dev/null | grep -E "$PAT" | tail -n 80
    echo "-- window"; dumpsys window windows 2>/dev/null | grep -iE 'island' | head -n 20
  } >> "$R" 2>&1
  h=$(logcat -d --pid="$q" -s HosIsland:I 2>/dev/null | grep 'top ' | tail -n 1)
  c=$(logcat -d --pid="$q" 2>/dev/null | grep 'calculateBigIslandY' | tail -n 1)
  if [ -n "$h" ]; then ui_print "- HosIsland: ${h#*HosIsland: }"; else ui_print "- HosIsland: нет строки"; fi
  if [ -n "$c" ]; then ui_print "- calculateBigIslandY: ${c#*calculateBigIslandY }"; else ui_print "- calculateBigIslandY: нет строки"; fi
  ui_print "- VerifyError: $(logcat -d 2>/dev/null | grep -c VerifyError)"
fi
chown 1023:1023 "$R" 2>/dev/null; chmod 0664 "$R"; chcon u:object_r:media_rw_data_file:s0 "$R" 2>/dev/null
ui_print " "
ui_print "- Отчёт: Загрузки/hos_island_report.txt - пришли его мне."
abort "- Готово. Этот zip сам НЕ устанавливается (так задумано)."
