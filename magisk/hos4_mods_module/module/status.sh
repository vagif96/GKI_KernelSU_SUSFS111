#!/system/bin/sh
# prints what is active (used by action.sh and the installer)
MODDIR=${MODDIR:-${0%/*}}
. "$MODDIR/common.sh"
lines | while IFS='|' read -r name tgt smd5 ssize mmd5 file hide; do
  if is_mod "$tgt" "$MODDIR/$file" "$mmd5" "$ssize"; then s="РАБОТАЕТ"
  elif is_stock "$tgt" "$smd5" "$ssize"; then s="не включён (сток) — нужна перезагрузка"
  else s="файл прошивки другой — пропущен"; fi
  printf '%-12s %s\n' "$name:" "$s"
done
for kv in $PROPS; do k=${kv%%=*}; echo "$k = $(getprop "$k")"; done
[ -f "$MODDIR/disabled" ] && echo "!!! Моды отключены защитой: 2 загрузки подряд не завершились."
