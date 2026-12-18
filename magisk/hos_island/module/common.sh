# shared by all scripts of the module (MODDIR must be set before sourcing)
T=/product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
S=$MODDIR/MIUISystemUIPlugin.apk
BAK=$MODDIR/orig.apk
BUNDLED=$MODDIR/orig_5b20ba41.apk
LOG=$MODDIR/log.txt
NEW=d2aef3bd091fa501b6c13f1f07ec00af
# plugin v2 (lift only, island still moved by the burn-in guard): replaced by v3, never kept as the backup
V2=73409ee2746a291c3662ba9313d6095c
# plugins v3 may replace and the backup may be: ours with power menu, island v1, old power menu, stock
ORIG_OK="5b20ba4144f2f67b8a78f60b8f8375e7 661f510b60c5735cf2b9962e05c3df4f 442d79f2c8327526fa9b3997c2f60ffb 911dd461e675d81d2f7d4f5953585f3e"
OK="$ORIG_OK $V2"
K=hos_island_offset
MP=/dev/hos_prod
log() { echo "$(date '+%m-%d %H:%M:%S') $1" >> "$LOG"; }
md5() { md5sum "$1" 2>/dev/null | awk '{print $1}'; }
ctx_of() { c=$(ls -Z "$1" 2>/dev/null | awk '{print $1}'); case "$c" in u:*) echo "$c" ;; *) echo u:object_r:system_file:s0 ;; esac; }
known() { case " $OK " in *" $1 "*) return 0 ;; esac; return 1; }
known_orig() { case " $ORIG_OK " in *" $1 "*) return 0 ;; esac; return 1; }

# /product (RW firmware, ext4) opened for writing at $MP; /product itself stays read-only.
# A module bind is not seen by SystemUI (root manager hides module mounts from apps),
# so the plugin file itself is replaced, like the recovery zip does.
# MIUI puts an overlay (mi_ext on top of product) over /product/app; it keeps the plugin file it
# looked up at boot, so a file replaced underneath is only seen after a FULL (kernel) reboot.
prod_rw() {
  D=$(awk '$2=="/product" && $3=="ext4" {print $1; exit}' /proc/mounts)
  [ -n "$D" ] || return 1
  umount $MP 2>/dev/null; mkdir -p $MP
  blockdev --setrw "$D" 2>/dev/null
  # the 2nd mount must match the superblock state (this RW firmware keeps it read-write)
  SBRO=1
  mount -t ext4 -o ro "$D" $MP 2>/dev/null || { SBRO=0; mount -t ext4 -o rw "$D" $MP; } || return 2
  mount -o remount,rw $MP || { umount $MP; return 3; }
  [ -f "$MP/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk" ] || { prod_done; return 4; }
  return 0
}
# back to the state it was in (read-only only if it was read-only before)
prod_done() { sync; [ "$SBRO" = 1 ] && mount -o remount,ro $MP 2>/dev/null; umount $MP 2>/dev/null; rmdir $MP 2>/dev/null; }
# atomic replace: new copy next to it, check, rename (a running SystemUI keeps the old file open)
put_plugin() {
  F=$MP/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
  ctx=$(ctx_of "$F"); want=$(md5 "$1"); INPLACE=0
  sz=$(stat -c %s "$1"); fb=$(stat -f -c '%f %S' "$MP" 2>/dev/null | awk '{printf "%.0f", $1 * $2}')
  if [ -z "$fb" ] || [ "$fb" -lt $((sz + 2097152)) ]; then
    # not enough room for a second copy (product is packed tight): overwrite in place
    INPLACE=1
    cat "$1" > "$F" || return 1
    rm -rf "$MP/app/MIUISystemUIPlugin/oat"
    sync
    [ "$(md5 "$F")" = "$want" ] || return 4
    return 0
  fi
  cp -f "$1" "$F.hosnew" || { rm -f "$F.hosnew"; return 1; }
  chown 0:0 "$F.hosnew"; chmod 0644 "$F.hosnew"; chcon "$ctx" "$F.hosnew" 2>/dev/null
  sync
  [ "$(md5 "$F.hosnew")" = "$want" ] || { rm -f "$F.hosnew"; return 2; }
  mv -f "$F.hosnew" "$F" || { rm -f "$F.hosnew"; return 3; }
  rm -rf "$MP/app/MIUISystemUIPlugin/oat"
  sync
  [ "$(md5 "$F")" = "$want" ] || return 4
  return 0
}
clear_caches() {
  rm -rf /data/system/package_cache/* 2>/dev/null
  rm -f /data/dalvik-cache/arm64/*MIUISystemUIPlugin* 2>/dev/null
}
# put the saved old plugin back (crash rescue / uninstall); 0 = restored
restore_orig() {
  [ -f "$BAK" ] && known_orig "$(md5 "$BAK")" || return 5
  prod_rw || return $?
  if [ "$(md5 "$MP/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk")" != "$NEW" ]; then prod_done; return 6; fi
  put_plugin "$BAK"; r=$?
  prod_done; clear_caches
  return $r
}
# real SystemUI crashes in Android's crash log (Java FATAL and native); a restart by the toolbox,
# LSPosed etc. or an old process still exiting is NOT a crash
DL=/data/media/0/Download
sui_crashes() { logcat -d -b crash 2>/dev/null | grep -cE 'Process: com\.android\.systemui, PID|>>> com\.android\.systemui <<<'; }
save_crash() {
  f=$DL/hos_island_crash.txt
  { echo "== $(date) $1"; logcat -d -b crash 2>/dev/null | grep -B3 -A45 -E 'Process: com\.android\.systemui, PID|>>> com\.android\.systemui <<<' | tail -n 150; } >> "$f" 2>&1
  chown 1023:1023 "$f" 2>/dev/null; chmod 0664 "$f"; chcon u:object_r:media_rw_data_file:s0 "$f" 2>/dev/null
}
# the file Android sees was replaced underneath (link count 0): needs a full reboot
stale() { [ "$(stat -c %h "$T" 2>/dev/null)" = 0 ]; }
full_reboot() { sync; svc power reboot 2>/dev/null || /system/bin/reboot; }
# inode of the plugin file SystemUI has loaded vs. the file in /product now
sui_loaded() {
  p=$(pidof com.android.systemui); [ -n "$p" ] || return 1
  i=$(stat -c %i "$T" 2>/dev/null)
  grep -i MIUISystemUIPlugin /proc/$p/maps 2>/dev/null | awk '{print $5}' | grep -qx "$i"
}
