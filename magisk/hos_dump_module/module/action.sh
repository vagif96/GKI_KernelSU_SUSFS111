#!/system/bin/sh
# dump the dynamic partitions of the active slot for the RW rebuild
S=$(getprop ro.boot.slot_suffix)
D=/data/media/0/hos_dump
PARTS="system system_ext product odm vendor vendor_dlkm system_dlkm mi_ext mi_product"
need=0
for p in $PARTS; do b=/dev/block/mapper/$p$S; [ -e "$b" ] && need=$((need + $(blockdev --getsize64 "$b") / 1048576)); done
free=$(df -m /data | awk 'NR==2 {print $4}')
echo "Слот: $S   нужно: ${need} МБ   свободно: ${free} МБ"
[ -n "$free" ] && [ "$free" -lt $((need + 1024)) ] && { echo "! Мало места — освободи и запусти снова."; exit 1; }
mkdir -p "$D"; rm -f "$D/md5.txt" "$D/md5.tmp"
echo "Папка: Внутренняя память / hos_dump"
echo "Не закрывай этот экран до слова «Готово» (2–5 минут)."
echo ""
for p in $PARTS; do
  b=/dev/block/mapper/$p$S
  if [ ! -e "$b" ]; then echo "$p: раздела нет — пропуск"; continue; fi
  sz=$(blockdev --getsize64 "$b")
  echo "$p: $((sz / 1048576)) МБ — снимаю..."
  if ! dd if="$b" of="$D/$p.img" bs=4194304 2>/dev/null; then echo "  ! ошибка чтения"; continue; fi
  [ "$(stat -c %s "$D/$p.img")" = "$sz" ] || echo "  ! размер не совпал"
  m=$(md5sum "$D/$p.img" | cut -d' ' -f1)
  echo "$m  $p.img" >> "$D/md5.tmp"
  echo "  ok  md5 $m"
done
{ echo "# slot $S  $(getprop ro.build.version.incremental)  $(getprop ro.roos.version)  $(date '+%Y-%m-%d %H:%M')"; cat "$D/md5.tmp"; } > "$D/md5.txt"; rm -f "$D/md5.tmp"
chown -R 1023:1023 "$D"; chmod 0775 "$D"; chmod 0664 "$D"/*
chcon -R u:object_r:media_rw_data_file:s0 "$D" 2>/dev/null
echo ""
echo "Готово. Файлы: hos_dump/*.img + md5.txt"
