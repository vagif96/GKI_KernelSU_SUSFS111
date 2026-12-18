# Read-only report about A/B slots. Changes nothing, always aborts (never installs itself).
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
PFS=$(mnt /product | awk '{print $3}')
PDM=$(mnt /product | awk '{print $2}')
PLG=$(md5 /product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk)
LAST=$(ls -1t "$UL" 2>/dev/null | head -n 1)
{
  echo "== $(date)  uptime $(cut -d' ' -f1 /proc/uptime) s"
  echo "slot_suffix=$SFX  bootconfig: $(grep -o 'androidboot.slot_suffix = "[^"]*"' /proc/bootconfig 2>/dev/null)"
  echo "build: $(getprop ro.build.version.incremental) | system date: $(getprop ro.system.build.date) | product date: $(getprop ro.product.build.date) | system_ext date: $(getprop ro.system_ext.build.date)"
  echo "fingerprint: $(getprop ro.build.fingerprint)"
  echo "virtual_ab: $(getprop ro.virtual_ab.enabled) compression: $(getprop ro.virtual_ab.compression.enabled)"
  echo "== mounted (device, dm name, fs)"
  for m in / /system_ext /product /vendor /odm /mi_ext /vendor_dlkm /system_dlkm; do echo "$m: $(mnt $m)"; done
  echo "== plugin /product: $PLG (73409ee2... = island v2)"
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
} > "$R" 2>&1
chown 1023:1023 "$R" 2>/dev/null; chmod 0664 "$R"; chcon u:object_r:media_rw_data_file:s0 "$R" 2>/dev/null

case "$SFX" in _a) S=A ;; _b) S=B ;; *) S="? ($SFX)" ;; esac
ui_print " "
ui_print "  Проверка слотов A/B (ничего не меняет)"
ui_print " "
ui_print "- Телефон сейчас загружен со слота: $S"
case "$PFS" in
  ext4) ui_print "- Система на нём: RW (product ext4, раздел $PDM)" ;;
  erofs) ui_print "- Система на нём: НЕ RW (product erofs, раздел $PDM)" ;;
  *) ui_print "- product: ${PFS:-?} ($PDM)" ;;
esac
[ "$PLG" = 73409ee2746a291c3662ba9313d6095c ] && ui_print "- Плагин острова v2 на месте" || ui_print "- Плагин острова: другой ($(echo "$PLG" | cut -c1-8))"
if [ -n "$LAST" ]; then
  ui_print "- Последний журнал обновлений: $(stat -c %y "$UL/$LAST" 2>/dev/null | cut -c1-16) ($LAST)"
  grep -aq 'Update successfully applied' "$UL/$LAST" 2>/dev/null && ui_print "  (успешно установлено)"
else
  ui_print "- Журналов обновлений OTA нет"
fi
ui_print " "
ui_print "- Подробно: Загрузки/hos_slot_check.txt - пришли файл."
abort "- Проверка закончена, модуль не устанавливается (так и задумано)."
