# Frees space at install time, then aborts (never installs itself):
#  1. Android trash in internal storage: every ".trashed-<expiry>-<name>" file or folder
#     (MediaStore trash, what Files / Gallery show as recently deleted) is deleted for good;
#  2. our old partition images in /data/local/tmp (pushed by adb while building the RW firmware);
#  3. (v2) app caches: "pm trim-caches" with a target bigger than the flash = installd frees every
#     app's cache dir (internal and Android/data/<pkg>/cache), same as Android does when space runs out.
# Media index is rescanned in the background so the deleted items vanish from the apps.
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
command -v abort >/dev/null 2>&1 || abort() { ui_print "$1"; exit 1; }
M=/data/media/0
TMPD=/data/local/tmp
OLD_IMGS="system.img system_ext.img odm.img product.img vendor.img mi_ext.img super_new.img boot_ksu.img init_boot_ksu.img pk_data.tar"
gb() { awk -v k="$1" 'BEGIN { printf "%.2f", k * 1024 / 1e9 }'; }
free_k() { df -k /data 2>/dev/null | awk 'NR > 1 { print $4; exit }'; }
F0=$(free_k)
ui_print " "
ui_print "  Очистка места: корзина, старые образы, кэш"
ui_print " "
ui_print "- Свободно сейчас: $(gb "$F0") ГБ"
ui_print " "
ui_print "- Корзина (удаляется навсегда):"
L=/dev/hos_cleanup_list; rm -f $L
find "$M" -xdev -name '.trashed-*' -prune -exec du -sk {} \; 2>/dev/null > $L
if [ -s $L ]; then
  # name without the ".trashed-<time>-" prefix, path inside the internal storage
  awk -v m="$M/" '{ k = $1; $1 = ""; sub(/^ /, ""); p = $0; sub(m, "", p); gsub(/\.trashed-[0-9]+-/, "", p); printf "  %.2f ГБ  %s\n", k * 1024 / 1e9, p }' $L | sort -rn | head -n 15 | while IFS= read -r l; do ui_print "$l"; done
  n=$(wc -l < $L); [ "$n" -gt 15 ] && ui_print "  … и ещё $((n - 15))"
  find "$M" -xdev -name '.trashed-*' -prune -exec rm -rf {} + 2>/dev/null
  left=$(find "$M" -xdev -name '.trashed-*' -prune 2>/dev/null | wc -l)
  [ "$left" = 0 ] && ui_print "  удалено: $n" || ui_print "! не удалилось: $left"
else
  ui_print "  пусто"
fi
rm -f $L
ui_print " "
ui_print "- Старые образы разделов (наши, от сборки прошивки):"
k=0
for f in $OLD_IMGS; do
  p=$TMPD/$f
  [ -f "$p" ] || continue
  s=$(du -sk "$p" | awk '{ print $1 }')
  rm -f "$p" && { ui_print "  $(gb "$s") ГБ  $f"; k=1; }
done
[ $k = 0 ] && ui_print "  нет"
# anything big left there is not ours: only counted, not touched
o=$(find "$TMPD" -xdev -type f -size +100000k 2>/dev/null | while read -r f; do du -sk "$f"; done | awk '{ n++; t += $1 } END { if (n) printf "%d %.0f", n, t }')
[ -n "$o" ] && ui_print "  не тронуто (не наше): ${o% *} файл(ов), $(gb "${o#* }") ГБ"
ui_print " "
ui_print "- Кэш приложений:"
C0=$(free_k)
if pm trim-caches 9999G >/dev/null 2>&1; then
  sync
  ui_print "  очищен: $(gb $(awk -v a="$C0" -v b="$(free_k)" 'BEGIN { printf "%.0f", b - a }')) ГБ"
  ui_print "  (приложения заново наберут нужное - первые запуски чуть дольше)"
else
  ui_print "! не получилось (pm trim-caches)"
fi
# media index: drop the deleted items from Files / Gallery (best effort, runs on after the installer)
( content call --uri content://media --method scan_volume --arg external_primary >/dev/null 2>&1 & )
sync
F1=$(free_k)
ui_print " "
ui_print "- Освобождено: $(gb $(awk -v a="$F0" -v b="$F1" 'BEGIN { printf "%.0f", b - a }')) ГБ"
ui_print "- Свободно теперь: $(gb "$F1") ГБ"
ui_print " "
sleep 2
abort "- Готово. Модуль не устанавливается (так и задумано)."
