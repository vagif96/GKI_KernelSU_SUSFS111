# install-time checks: our files intact, firmware files are the expected stock ones
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
MODDIR=$MODPATH
. "$MODPATH/common.sh"
ui_print "- Проверка файлов модуля..."
bad=0
for l in $(lines | tr ' ' '_'); do
  name=$(echo "$l" | cut -d'|' -f1); mmd5=$(echo "$l" | cut -d'|' -f5); file=$(echo "$l" | cut -d'|' -f6)
  [ "$(md5 "$MODPATH/$file")" = "$mmd5" ] || { ui_print "  ! $name: файл в модуле повреждён"; bad=1; }
done
[ $bad = 1 ] && abort "! Архив повреждён — скачай заново."
ui_print "- Проверка файлов прошивки (минуту, Настройки большие)..."
for l in $(lines | tr ' ' '_'); do
  name=$(echo "$l" | cut -d'|' -f1); tgt=$(echo "$l" | cut -d'|' -f2); smd5=$(echo "$l" | cut -d'|' -f3); mmd5=$(echo "$l" | cut -d'|' -f5)
  m=$(md5 "$tgt")
  if [ "$m" = "$smd5" ]; then ui_print "  $name: сток — мод встанет"
  elif [ "$m" = "$mmd5" ]; then ui_print "  $name: мод уже активен"
  else ui_print "  ! $name: в прошивке другой файл ($m) — этот мод будет пропущен"; fi
done
set_perm_recursive "$MODPATH" 0 0 0755 0644 2>/dev/null
for s in post-fs-data.sh service.sh action.sh status.sh uninstall.sh; do chmod 0755 "$MODPATH/$s"; done
ui_print "- Готово. Перезагрузи телефон. Первая загрузка может быть дольше обычного."
