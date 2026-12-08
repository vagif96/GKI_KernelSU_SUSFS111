T=/odm/etc/camera/popsicle/bokehsettings.json
S=$MODDIR/bokehsettings.json
LOG=$MODDIR/log.txt
ORIG=034b458b0a7b3d59aaafc65dbc54023d
NEW=81b4eb8586912013be1e05b6fd95bb14
log() { echo "$(date '+%m-%d %H:%M:%S') $1" >> "$LOG"; }
cur() { md5sum "$T" 2>/dev/null | awk '{print $1}'; }
bind() {
  ctx=$(ls -Z "$T" | awk '{print $1}')
  chmod 0644 "$S"; chcon "$ctx" "$S" 2>/dev/null
  mount --bind "$S" "$T" && log "bind ok ($1) ctx=$ctx" || log "bind FAILED ($1)"
}
# how many cameras the camera service reports with mask N (6 = old, 14 = with ORIG)
masks() { dumpsys media.camera 2>/dev/null | grep -A1 stylizationTypeMask | grep -c "\[$1 \]"; }
