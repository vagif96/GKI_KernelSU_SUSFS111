LOG=$MODDIR/log.txt
log() { echo "$(date '+%m-%d %H:%M:%S') $1" >> "$LOG"; }
md5() { md5sum "$1" 2>/dev/null | awk '{print $1}'; }
size() { stat -c %s "$1" 2>/dev/null; }
ctx() { { /system/bin/ls -Zd "$1" 2>/dev/null || ls -Zd "$1" 2>/dev/null; } | awk '{print $1}' | grep -m1 '^u:'; }
# is the target still the stock file? apk: by size (fast), small files: by md5
is_stock() { # target stock_md5 stock_size
  if [ "$3" != "0" ]; then [ "$(size "$1")" = "$3" ]; else [ "$(md5 "$1")" = "$2" ]; fi
}
is_mod() { # target mod_file mod_md5 stock_size
  if [ "$4" != "0" ]; then [ "$(size "$1")" = "$(size "$2")" ]; else [ "$(md5 "$1")" = "$3" ]; fi
}
lines() { grep -v '^#' "$MODDIR/list.txt" | grep '|'; }
PROPS="debug.config.media.video.ais.support=true debug.config.media.video.frc.support=true"
