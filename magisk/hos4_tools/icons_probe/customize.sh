# One-shot, read only: who overrides dimen/status_bar_padding_bottom of SystemUI (our baked
# 20 dp has no effect on screen). Report: Download/hos_icons.txt. No module is left.
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
command -v abort >/dev/null 2>&1 || abort() { ui_print "$1"; exit 1; }
R=${HOS_ROOT:-}
OUT=$R/data/media/0/Download/hos_icons.txt
P=com.android.systemui
mkdir -p "${OUT%/*}"
: > "$OUT" || abort "! Не могу записать отчёт в Загрузки"
sec() { echo; echo "== $1"; }
ui_print " "
ui_print "- Собираю отчёт о значках, 5-10 секунд"
V=$(cmd overlay lookup --verbose $P $P:dimen/status_bar_padding_bottom 2>&1)
{
  sec "file"; md5sum $R/system_ext/priv-app/MiuiSystemUI/MiuiSystemUI.apk; pm path $P
  sec "screen"; wm size; wm density; getprop persist.sys.miui_resolution
  sec "padding_bottom"; echo "$V"
  for d in status_bar_padding_top status_bar_height status_bar_icon_height; do
    sec "$d"; cmd overlay lookup --verbose $P $P:dimen/$d
  done
  sec "overlays of SystemUI"; cmd overlay list $P
  sec "enabled overlays"; cmd overlay list | grep -F '[x]'
  sec "overlay dump"
  for o in $(cmd overlay list $P | sed -n 's/^\[x\] //p'); do cmd overlay dump $o; done
  sec "overlay files"
  ls -l $R/data/resource-cache 2>/dev/null | grep -iE 'systemui|frro|sbl'
  ls $R/product/overlay $R/system_ext/overlay $R/vendor/overlay $R/odm/overlay $R/mi_ext/product/overlay 2>/dev/null | grep -iE 'systemui|status|:$'
  sec "theme"; ls -l $R/data/system/theme 2>/dev/null
  sec "settings"
  settings list system | grep -iE '^hos_|status_?bar|padding'
  settings list secure | grep -iE 'status_?bar_|padding'
  sec "modules"
  for m in $R/data/adb/modules/*; do [ -d "$m" ] && echo "${m##*/} $([ -f "$m/disable" ] && echo off || echo on)"; done
  sec "lsposed scope"
  for f in $R/data/adb/lspd/config/modules_config.db $R/data/adb/lspd/config/modules_config.db-wal; do
    [ -f "$f" ] && tr -c 'A-Za-z0-9._' '\n' < "$f" | grep -E '^[a-zA-Z][A-Za-z0-9_]*(\.[A-Za-z0-9_]+){2,}$' | sort -u
  done
} >> "$OUT" 2>&1
chown 1023:1023 "$OUT" 2>/dev/null; chmod 0664 "$OUT" 2>/dev/null
chcon u:object_r:media_rw_data_file:s0 "$OUT" 2>/dev/null
ui_print "  Сейчас система берёт: $(echo "$V" | tail -n 1)"
ui_print " "
ui_print "  Готово: Загрузки/hos_icons.txt - пришли его"
ui_print "  Ниже будет «ошибка установки» - так задумано:"
ui_print "  модуль не ставится, ничего не изменено."
sleep 2
abort "  (модуль не устанавливается)"
