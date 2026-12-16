#!/system/bin/sh
# Which system apps / jars read or write the boost-charging setting key?
# Read-only: copies the hits to Download/hos_fastcharge, changes nothing in the system.
KEY=key_fast_charge_enabled
D=${HOS_OUT:-/data/media/0/Download/hos_fastcharge}
R="$D/report.txt"
mkdir -p "$D" && rm -rf "$D"/* "$D"/.l "$D"/.h
say() { echo "$1"; echo "$1" >> "$R"; }

ROOTS=""
for r in ${HOS_ROOTS:-/system /system_ext /product /mi_ext /odm}; do [ -d "$r" ] && ROOTS="$ROOTS $r"; done
say "# $(getprop ro.build.version.incremental)  $(date '+%Y-%m-%d %H:%M')"
say "Ищу $KEY в:$ROOTS + обновлениях системных приложений"
find $ROOTS -type f \( -name '*.apk' -o -name '*.jar' \) 2>/dev/null > "$D/.l"
# system apps updated into /data/app (their code there overrides the system file)
pm list packages -f -s 2>/dev/null | sed -n 's/^package:\(\/data\/app\/.*\.apk\)=.*/\1/p' >> "$D/.l"
n=$(wc -l < "$D/.l"); i=0
echo "Файлов: $n. Это займёт 1–4 минуты, не закрывай экран."
: > "$D/.h"
while IFS= read -r f; do
  i=$((i + 1)); [ $((i % 100)) -eq 0 ] && echo "  ... $i / $n"
  if unzip -p "$f" 'classes*.dex' 2>/dev/null | grep -q "$KEY"; then
    echo "$f" >> "$D/.h"
  fi
done < "$D/.l"
# dex kept only in oat (vdex/odex) - covers apps whose APK has no classes.dex
find $ROOTS -type f \( -name '*.vdex' -o -name '*.odex' \) 2>/dev/null | while IFS= read -r f; do
  grep -q "$KEY" "$f" 2>/dev/null && echo "$f" >> "$D/.h"
done

say ""
if [ ! -s "$D/.h" ]; then
  say "Ничего не найдено."
else
  say "Найдено:"
  while IFS= read -r f; do
    sz=$(stat -c %s "$f"); m=$(md5sum "$f" | cut -d' ' -f1)
    case "$f" in
      /data/app/*) d=${f%/*}; d=${d##*/}; name="${d%%-*}_${f##*/}" ;;
      *) name=${f##*/} ;;
    esac
    case "$f" in
      *.vdex|*.odex) say "  $f  (oat, $sz Б)" ;;
      *) say "  $f  ($sz Б, md5 $m)"; [ "$sz" -lt 419430400 ] && cp -f "$f" "$D/$name" ;;
    esac
  done < "$D/.h"
fi
rm -f "$D/.l" "$D/.h"
chown -R 1023:1023 "$D" 2>/dev/null; chmod 0775 "$D"; chmod 0664 "$D"/* 2>/dev/null
chcon -R u:object_r:media_rw_data_file:s0 "$D" 2>/dev/null
say ""
say "Готово. Папка: Загрузки/hos_fastcharge (report.txt + найденные файлы)."
