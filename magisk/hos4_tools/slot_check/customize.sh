# Read-only report about A/B slots and storage. Changes nothing, always aborts (never installs itself).
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
command -v abort >/dev/null 2>&1 || abort() { ui_print "$1"; exit 1; }
D=/data/media/0/Download
R=$D/hos_slot_check.txt
UL=/data/misc/update_engine_log
UP=/data/misc/update_engine/prefs
md5() { md5sum "$1" 2>/dev/null | awk '{print $1}'; }
# mount point -> "device dm-name fstype"
mnt() {
  awk -v m="$1" '$2==m {print $1, $3; exit}' /proc/mounts | while read -r dev fs; do
    n=""; b=${dev##*/}
    [ -r "/sys/block/$b/dm/name" ] && n=$(cat "/sys/block/$b/dm/name")
    echo "$dev ${n:--} $fs"
  done
}
rc() { "$@" >/dev/null 2>&1; echo $?; }
SFX=$(getprop ro.boot.slot_suffix)
# ---- storage (v2). Numbers go through awk: the shell may only have 32-bit arithmetic.
gb() { awk -v b="$1" 'BEGIN { printf "%.1f", b / 1e9 }'; }
BN=/dev/block/by-name; [ -d $BN ] || BN=/dev/block/bootdevice/by-name
# partitions of the whole flash: name and size in bytes (sysfs size is in 512-byte sectors)
parts() {
  for p in $BN/*; do
    d=$(readlink -f "$p"); s=$(cat "/sys/class/block/${d##*/}/size" 2>/dev/null)
    echo "${p##*/} ${s:-0}"
  done
}
PARTS=$(parts)
# userdata / super / fixed slot A / fixed slot B / other
read -r P_DATA P_SUPER P_A P_B P_OTHER P_ALL <<EOF2
$(echo "$PARTS" | awk '{b = $2 * 512; all += b
  if ($1 == "userdata") u += b; else if ($1 == "super") s += b
  else if ($1 ~ /_a$/) a += b; else if ($1 ~ /_b$/) bb += b; else o += b }
  END { printf "%.0f %.0f %.0f %.0f %.0f %.0f\n", u, s, a, bb, o, all }')
EOF2
# whole flash = all UFS LUNs (sda, sdb, ...)
FLASH=$(cat /sys/block/sd*/size 2>/dev/null | awk '{ t += $1 * 512 } END { printf "%.0f", t }')
# super: what each slot occupies inside it (lpdump of the current metadata)
read -r L_A L_B L_COW L_OTHER L_SIZE <<EOF2
$(lpdump 2>/dev/null | awk '/^Partition table:/ {pt = 1} /^Super partition layout:/ || /^Block device table:/ {pt = 0}
  pt && /^ *Name:/ {n = $2}
  pt && / linear / {sec = $3 - $1 + 1; if (n ~ /-cow$/) c += sec; else if (n ~ /_b$/) b += sec; else if (n ~ /_a$/) a += sec; else o += sec}
  /^ *Size: [0-9]+ bytes/ && !sz {sz = $2}
  END { printf "%.0f %.0f %.0f %.0f %.0f\n", a * 512, b * 512, c * 512, o * 512, sz }')
EOF2
[ "${L_SIZE:-0}" = 0 ] && L_SIZE=$P_SUPER
B_PARTS=$(lpdump 2>/dev/null | awk '/^Partition table:/ {pt = 1} /^Super partition layout:/ {pt = 0} pt && /^ *Name:/ {n = $2} pt && / linear / && n ~ /_b$/ {s[n] += $3 - $1 + 1} END {for (k in s) printf "%s %.2f GB; ", k, s[k] * 512 / 1e9}')
# /data (1K blocks): size used free
read -r D_SIZE D_USED D_FREE <<EOF2
$(df -k /data 2>/dev/null | awk 'NR > 1 { printf "%.0f %.0f %.0f\n", $2 * 1024, $3 * 1024, $4 * 1024; exit }')
EOF2
# no UFS LUNs in sysfs: fall back to the sum of the partitions
awk -v f="$FLASH" -v p="$P_ALL" 'BEGIN { exit !(f < p) }' && FLASH=$P_ALL
# total shown by Android settings: (data + system size) rounded up to 2^k GB (FileUtils.roundStorageSize)
ROOT=$(df -k / 2>/dev/null | awk 'NR > 1 { printf "%.0f", $2 * 1024; exit }')
ROUND=$(awk -v d="$D_SIZE" -v r="${ROOT:-0}" 'BEGIN { v = 1; while (v * 1e9 < d + r) v *= 2; printf "%.0f", v * 1e9 }')
# leftovers of OTA updates on /data (downloaded payloads, snapshot COW images)
OTA_DIRS="/data/ota_package /data/ota /data/gsi /data/misc/update_engine /data/misc/snapshotctl_log"
OTA=$(for d in $OTA_DIRS; do [ -d "$d" ] && du -sk "$d" 2>/dev/null; done | awk '{ t += $1 * 1024 } END { printf "%.0f", t }')
PFS=$(mnt /product | awk '{print $3}')
PDM=$(mnt /product | awk '{print $2}')
PLG=$(md5 /product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk)
LAST=$(ls -1t "$UL" 2>/dev/null | head -n 1)
ui_print "- Считаю место в памяти (до 1-2 минут)…"
MEDIA=$(timeout 120 du -k -d 1 /data/media/0 2>/dev/null)
M_ALL=$(echo "$MEDIA" | awk '$2 == "/data/media/0" { printf "%.0f", $1 * 1024 }')
{
  echo "== $(date)  uptime $(cut -d' ' -f1 /proc/uptime) s"
  echo "slot_suffix=$SFX  bootconfig: $(grep -o 'androidboot.slot_suffix = "[^"]*"' /proc/bootconfig 2>/dev/null)"
  echo "build: $(getprop ro.build.version.incremental) | system date: $(getprop ro.system.build.date) | product date: $(getprop ro.product.build.date) | system_ext date: $(getprop ro.system_ext.build.date)"
  echo "fingerprint: $(getprop ro.build.fingerprint)"
  echo "virtual_ab: $(getprop ro.virtual_ab.enabled) compression: $(getprop ro.virtual_ab.compression.enabled)"
  echo "== mounted (device, dm name, fs)"
  for m in / /system_ext /product /vendor /odm /mi_ext /vendor_dlkm /system_dlkm; do echo "$m: $(mnt $m)"; done
  echo "== plugin /product: $PLG (73409ee2 = island v2, d2aef3bd = v3)"
  echo "== bootctl (read only)"
  if command -v bootctl >/dev/null 2>&1; then
    for c in get-number-slots get-current-slot get-active-boot-slot get-snapshot-merge-status; do echo "$c: $(bootctl $c 2>&1 | tr '\n' ' ')"; done
    for s in 0 1; do
      echo "slot $s ($(bootctl get-suffix $s 2>&1)): is-slot-bootable rc=$(rc bootctl is-slot-bootable $s) out=[$(bootctl is-slot-bootable $s 2>&1 | tr '\n' ' ')], is-slot-marked-successful rc=$(rc bootctl is-slot-marked-successful $s) out=[$(bootctl is-slot-marked-successful $s 2>&1 | tr '\n' ' ')]"
    done
  else echo "no bootctl"; fi
  echo "== boot reasons"
  for p in ro.boot.bootreason sys.boot.reason sys.boot.reason.last persist.sys.boot.reason persist.sys.boot.reason.history; do echo "$p=$(getprop $p | tr '\n' ' ')"; done
  echo "== super (lpdump: partitions and size in sectors)"
  lpdump 2>&1 | awk '/Name:/ {n=$2} /Group:/ {g=$2} /linear/ {s=$1; e=$3; printf "%s %s %s..%s\n", n, g, s, e}' | head -n 40
  echo "== snapshotctl"; snapshotctl dump 2>&1 | head -n 40
  echo "== update_engine prefs"
  for f in "$UP"/*; do [ -f "$f" ] && echo "$(basename "$f")=$(head -c 120 "$f" | tr '\n' ' ')"; done
  echo "== update_engine logs"; ls -la "$UL" 2>&1 | tail -n 12
  for f in $(ls -1t "$UL" 2>/dev/null | head -n 3); do
    echo "--- $f"
    grep -aE 'target_slot|source_slot|Update successfully applied|ErrorCode::|kSuccess|SetActiveBootSlot|MarkBootSuccessful|Marking booted slot|Payload|payload_|url|Merge|merge|snapshot' "$UL/$f" 2>/dev/null | cut -c1-260 | tail -n 40
  done
  echo "== ota dirs"; ls -la /data/ota_package /data/ota 2>&1 | head -n 20
  echo "== STORAGE (bytes; GB = 10^9 like Android settings)"
  echo "flash (all UFS LUNs): $FLASH = $(gb $FLASH) GB"
  for l in /sys/block/sd*; do echo "  ${l##*/}: $(awk '{ printf "%.0f", $1 * 512 }' $l/size)"; done
  echo "partitions total: $P_ALL = $(gb $P_ALL) GB, not in any partition: $(gb $(awk -v f=$FLASH -v p=$P_ALL 'BEGIN { printf "%.0f", f - p }')) GB"
  echo "userdata: $P_DATA = $(gb $P_DATA) GB"
  echo "super: $P_SUPER = $(gb $P_SUPER) GB (lpdump size $L_SIZE)"
  echo "fixed slot A (*_a): $(gb $P_A) GB, fixed slot B (*_b): $(gb $P_B) GB, other: $(gb $P_OTHER) GB"
  echo "-- partitions bigger than 50 MB"
  echo "$PARTS" | awk '$2 * 512 > 50e6 { printf "  %s %.2f GB\n", $1, $2 * 512 / 1e9 }' | sort
  echo "-- slot B fixed partitions"
  echo "$PARTS" | awk '$1 ~ /_b$/ { printf "%s %.1fMB; ", $1, $2 * 512 / 1e6 }'; echo
  echo "== super content: slot A $(gb $L_A) GB, slot B $(gb $L_B) GB, cow $(gb $L_COW) GB, other $(gb $L_OTHER) GB"
  echo "slot B in super: ${B_PARTS:-none}"
  echo "== /data: size $(gb $D_SIZE) GB, used $(gb $D_USED) GB, free $(gb $D_FREE) GB; / size $(gb ${ROOT:-0}) GB; settings total $(gb $ROUND) GB"
  df -h /data 2>&1 | tail -n 1
  echo "== OTA leftovers: $(gb $OTA) GB"
  for d in $OTA_DIRS; do [ -d "$d" ] && echo "  $d $(du -sk "$d" 2>/dev/null | awk '{ printf "%.2f GB", $1 * 1024 / 1e9 }')"; done
  echo "== media /data/media/0 (KB, top folders)"
  echo "$MEDIA" | sort -rn | head -n 15
  echo "== files over 1 GB in media"
  timeout 60 find /data/media/0 -xdev -type f -size +1000000k 2>/dev/null | while read -r f; do echo "  $(du -k "$f" | awk '{ printf "%.2f GB", $1 * 1024 / 1e9 }') ${f#/data/media/0/}"; done | head -n 20
  echo "== big files outside media (folder only)"
  timeout 90 find /data -xdev -type f -size +400000k 2>/dev/null | grep -v '^/data/media/' | while read -r f; do echo "  $(du -k "$f" | awk '{ printf "%.2f GB", $1 * 1024 / 1e9 }') $(echo "$f" | cut -d/ -f1-3)"; done | head -n 20
  echo "== dumpsys diskstats (Android's own figures, refreshed about once a day)"
  dumpsys diskstats 2>/dev/null | grep -E 'Free:|Size:' | grep -vE 'Package|App Sizes|Cache Sizes|App Data Sizes'
} > "$R" 2>&1
chown 1023:1023 "$R" 2>/dev/null; chmod 0664 "$R"; chcon u:object_r:media_rw_data_file:s0 "$R" 2>/dev/null

case "$SFX" in _a) S=A ;; _b) S=B ;; *) S="? ($SFX)" ;; esac
ui_print " "
ui_print "  Проверка слотов A/B и памяти (ничего не меняет)"
ui_print " "
ui_print "- Телефон сейчас загружен со слота: $S"
case "$PFS" in
  ext4) ui_print "- Система на нём: RW (product ext4, раздел $PDM)" ;;
  erofs) ui_print "- Система на нём: НЕ RW (product erofs, раздел $PDM)" ;;
  *) ui_print "- product: ${PFS:-?} ($PDM)" ;;
esac
case "$PLG" in
  d2aef3bd091fa501b6c13f1f07ec00af) ui_print "- Плагин острова v3 на месте" ;;
  73409ee2746a291c3662ba9313d6095c) ui_print "- Плагин острова v2 на месте" ;;
  *) ui_print "- Плагин острова: другой ($(echo "$PLG" | cut -c1-8))" ;;
esac
if [ -n "$LAST" ]; then
  ui_print "- Последний журнал обновлений: $(stat -c %y "$UL/$LAST" 2>/dev/null | cut -c1-16) ($LAST)"
  grep -aq 'Update successfully applied' "$UL/$LAST" 2>/dev/null && ui_print "  (успешно установлено)"
else
  ui_print "- Журналов обновлений OTA нет"
fi
ui_print " "
ui_print "  Память"
ui_print "- Вся память телефона: $(gb $FLASH) ГБ"
ui_print "  твои данные (userdata): $(gb $P_DATA) ГБ"
ui_print "  остальное (система обоих слотов, модем, прошивки): $(gb $(awk -v f=$FLASH -v u=$P_DATA 'BEGIN { printf "%.0f", f - u }')) ГБ"
ui_print "- super (общий для A и B): $(gb $L_SIZE) ГБ"
ui_print "  слот A: $(gb $L_A) ГБ, слот B: $(gb $L_B) ГБ"
if awk -v b="$L_B" 'BEGIN { exit !(b < 1e6) }'; then
  ui_print "  => на слоте B в super ничего нет"
else
  ui_print "  => на слоте B есть копия системы"
fi
ui_print "- Постоянные разделы слота B (boot, modem…): $(gb $P_B) ГБ"
ui_print "  (есть всегда, размер не меняется, под медиа не отдать)"
ui_print "- В настройках Android всего $(gb $ROUND) ГБ; всё, что не раздел"
ui_print "  данных ($(gb $(awk -v a=$ROUND -v d=$D_SIZE 'BEGIN { printf "%.0f", a - d }')) ГБ), плюс служебные файлы Android"
ui_print "  показываются там как «Система»"
ui_print "- Раздел данных: $(gb $D_SIZE) ГБ, занято $(gb $D_USED), свободно $(gb $D_FREE)"
[ -n "$M_ALL" ] && ui_print "  из них медиа (фото, видео, загрузки…): $(gb $M_ALL) ГБ"
awk -v o="$OTA" 'BEGIN { exit !(o > 50e6) }' && ui_print "- Остатки обновлений OTA в данных: $(gb $OTA) ГБ"
ui_print " "
ui_print "- Подробно: Загрузки/hos_slot_check.txt - пришли файл."
abort "- Проверка закончена, модуль не устанавливается (так и задумано)."
