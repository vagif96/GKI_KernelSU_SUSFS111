# shared by all scripts of the module (MODDIR must be set before sourcing)
T=/product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
S=$MODDIR/MIUISystemUIPlugin.apk
LOG=$MODDIR/log.txt
NEW=73409ee2746a291c3662ba9313d6095c
# plugins this one may be put over: ours with power menu, island v1, old power menu, stock
OK="5b20ba4144f2f67b8a78f60b8f8375e7 661f510b60c5735cf2b9962e05c3df4f 442d79f2c8327526fa9b3997c2f60ffb 911dd461e675d81d2f7d4f5953585f3e"
K=hos_island_offset
log() { echo "$(date '+%m-%d %H:%M:%S') $1" >> "$LOG"; }
md5() { md5sum "$1" 2>/dev/null | awk '{print $1}'; }
ctx_of() { c=$(ls -Z "$1" 2>/dev/null | awk '{print $1}'); case "$c" in u:*) echo "$c" ;; *) echo u:object_r:system_file:s0 ;; esac; }
