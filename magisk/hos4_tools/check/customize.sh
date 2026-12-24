# One-shot check after a firmware update (install time, then the install is stopped on purpose,
# no module is left): for every file our mods replace - is it still OUR mod, the SAME as in 3.3
# (the update did not change it -> the old mod fits 1:1) or NEW (changed by the update -> the
# mod has to be rebuilt). Also slot, version, file systems, app updates in /data, modules.
# Screen: short; full report: Download/hos_check.txt
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
command -v abort >/dev/null 2>&1 || abort() { ui_print "$1"; exit 1; }
R=${HOS_ROOT:-}
OUT=$R/data/media/0/Download/hos_check.txt
mkdir -p "${OUT%/*}"
: > "$OUT"
say() { ui_print "$1"; echo "$1" >> "$OUT"; }
rep() { echo "$1" >> "$OUT"; }
md5() { md5sum "$1" 2>/dev/null | cut -d' ' -f1; }
# md5 = label (mod: ours; 33: stock 3.3; 34: stock 3.4, the mod for it exists)
KNOWN="
7bd0237c34c5375ef8b390465d09f662 mod Settings v8
d72f9bfde8d1416661aa7ecf84ce1e4a mod Settings v9 (Wi-Fi title)
9380569b16594145221a1b31264b0a07 33 Settings
95e85998a4cd2c4bfa05e7bae6781854 mod PowerKeeper v6
b3c8cdeed7525a45fb7991ce847b756d 33 PowerKeeper
107448df7ffadd9e6b9e1cab84882c12 mod MISettings
6861633d8628a45f492ff35430e84c76 33 MISettings
5b20ba4144f2f67b8a78f60b8f8375e7 mod plugin: power menu
73409ee2746a291c3662ba9313d6095c mod plugin: island v2
d2aef3bd091fa501b6c13f1f07ec00af mod plugin: island v3
88d4face45ea022c11268a75749db8b7 mod plugin: island v4
442d79f2c8327526fa9b3997c2f60ffb mod plugin: old power menu
911dd461e675d81d2f7d4f5953585f3e 33 plugin
b2caad61e1c07a0c7bf7315a62cf2293 33 plugin update 3.3
233909a0c54d0b07ce4743b33d872ae1 mod SystemUI icons (3.3)
eb9616fe1ad440ddd84e603439ba6551 33 SystemUI
16574e1102f311de53fc2fcea9ad4215 mod DevicesOverlay icons
aba17c9825aef4f0756c15ce554d5da4 33 DevicesOverlay
51f811028c6b2757ffec98b30114defc mod SystemUI icons (3.4)
c2be3657a4fd2ab61c9eee65f8626aa0 34 SystemUI 3.4
535d757b38a5a3760f0d117f9efc94e7 mod popsicle.xml
d3fb79c4947384e07d8d577507f55a91 33 popsicle.xml
3d6458b9e7da5eec067446fcdfdd82ba mod build.prop
882df96af18511c35dd1c03f2cfaf1af mod build.prop (3.4)
df41806eaf77c8f5fd3222e1cde945b5 33 build.prop
f8ef355ae45dd74e3904a90ffb3d18b2 mod audio
5828292ff6c33c9976a5fde13e3081da 33 audio
81b4eb8586912013be1e05b6fd95bb14 mod camera json
034b458b0a7b3d59aaafc65dbc54023d 33 camera json
"
# name | path | what our mod gives
FILES="Settings|/system_ext/priv-app/Settings/Settings.apk|иконки, Wi-Fi, батарея, О телефоне, 4-й AI
PowerKeeper|/system_ext/app/PowerKeeper/PowerKeeper.apk|60 Гц по приложениям
MISettings|/product/priv-app/MISettings/MISettings.apk|60 Гц по приложениям (список)
Плагин|/product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk|меню перезагрузки, остров
SystemUI|/system_ext/priv-app/MiuiSystemUI/MiuiSystemUI.apk|подъём значков (не действует, см. DevicesOverlay)
DevicesOverlay|/product/overlay/DevicesOverlay.apk|подъём значков
popsicle.xml|/product/etc/device_features/popsicle.xml|AI-обработка
build.prop|/product/etc/build.prop|AI-обработка (свойства)
Аудио|/odm/etc/audio_policy_engine_stream_volumes_mi.xml|громкость наушников/BT
Камера|/odm/etc/camera/popsicle/bokehsettings.json|камера ORIG"
ui_print " "
say "  Проверка после обновления"
say " "
say "- Версия: $(getprop ro.roos.version)  сборка: $(getprop ro.build.version.incremental)"
say "- Слот: $(getprop ro.boot.slot_suffix)"
fs=""
for m in /system_ext /product /odm; do
  t=$(awk -v m="$m" '$2 == m && $3 != "overlay" { print $3; exit }' /proc/mounts)
  fs="$fs ${m#/}=${t:-?}"
done
say "- Разделы:$fs"
say " "
say "  Файл: наш мод / как в 3.3 / НОВЫЙ"
echo "$FILES" | while IFS='|' read -r name path what; do
  [ -n "$name" ] || continue
  m=$(md5 "$R$path")
  k=$(echo "$KNOWN" | awk -v m="$m" '$1 == m { $1 = ""; sub(/^ /, ""); print; exit }')
  case "$k" in
    mod*) st="наш мод (${k#mod })" ;;
    33*) st="как в 3.3 - старый мод подойдёт" ;;
    34*) st="сток 3.4 - мод для него готов" ;;
    *) if [ -z "$m" ]; then st="НЕТ ФАЙЛА"; else st="НОВЫЙ - мод пересобрать"; fi ;;
  esac
  say "- $name: $st"
  rep "    $path  ${m:-missing}  $(stat -c %s "$R$path" 2>/dev/null)  ($what)"
done
say " "
p=$(pm path miui.systemui.plugin 2>/dev/null | head -n 1); p=${p#package:}
case "$p" in
  /data/*) say "- Плагин работает из обновления в /data (перекрывает системный)"; rep "    $p  $(md5 "$p")" ;;
  "") ;;
  *) rep "- plugin package path: $p" ;;
esac
rep "-- app versions"
for k in com.android.settings com.miui.powerkeeper com.xiaomi.misettings miui.systemui.plugin com.android.systemui; do
  v=$(dumpsys package "$k" 2>/dev/null | grep -m2 -e versionName -e 'versionCode=' | tr -s ' \n' ' ')
  c=$(dumpsys package "$k" 2>/dev/null | grep -m1 'codePath=' | tr -d ' ')
  rep "$k:$v $c"
done
h=$(md5 $R/system_ext/priv-app/Helper/Helper.apk)
rep "toolbox Helper.apk: ${h:-none}"
rep "kernel: $(uname -r)"
rep "modules: $(ls $R/data/adb/modules 2>/dev/null | tr '\n' ' ')"
for d in $R/data/adb/modules/*; do
  [ -d "$d" ] || continue
  s=""; [ -f "$d/disable" ] && s="$s off"; [ -f "$d/remove" ] && s="$s remove"
  [ -n "$s" ] && rep "  ${d##*/}:$s"
done
chown 1023:1023 "$OUT" 2>/dev/null; chmod 0664 "$OUT" 2>/dev/null
chcon u:object_r:media_rw_data_file:s0 "$OUT" 2>/dev/null
ui_print " "
ui_print "- Полный отчёт: Download/hos_check.txt - пришли его"
ui_print " "
ui_print "  Ниже будет «ошибка установки» - так задумано:"
ui_print "  модуль не ставится, проверка уже сделана."
sleep 2
abort "  (модуль не устанавливается)"
