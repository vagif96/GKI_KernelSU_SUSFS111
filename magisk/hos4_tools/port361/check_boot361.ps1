param([string]$Dir)
# [4.0] Read-only: compare the boot images of the 3.6.1 full firmware with the phone.
# Drag the "images" folder onto check_boot361.cmd. Writes boot_report.txt. Flashes nothing.
$root = $PSScriptRoot
$log = @()
function Say($t, $c = 'Gray') { Write-Host $t -ForegroundColor $c; $script:log += $t }
function Done($code) { $script:log | Out-File -LiteralPath (Join-Path $root 'boot_report.txt') -Encoding utf8; Write-Host ''; Read-Host 'Press Enter to close'; exit $code }
function Stop-Check($t) { Say "STOPPED: $t" 'Red'; Done 1 }
function Md5($p) { (Get-FileHash -LiteralPath $p -Algorithm MD5).Hash.ToLower() }

if (-not $Dir) { $Dir = Read-Host 'Drag the images folder into this window and press Enter' }
$Dir = $Dir.Trim().Trim('"').Trim("'")
if (-not $Dir -or -not (Test-Path -LiteralPath $Dir)) { Stop-Check "folder not found: $Dir" }
$found = @(Get-ChildItem -LiteralPath $Dir -Recurse -File -Filter 'init_boot*.img' | ForEach-Object { $_.DirectoryName } | Sort-Object -Unique)
if ($found.Count -eq 0) { Stop-Check "no init_boot.img in $Dir (drag the images folder of the full firmware)" }
if ($found.Count -gt 1) { Stop-Check "several image folders inside $Dir, drag only the 3.6.1 images folder" }
$img = $found[0]
Say "images: $img"

$adb = 'C:\platform-tools\adb.exe'
if (-not (Test-Path -LiteralPath $adb)) { Stop-Check "adb not found: $adb" }
if ((& $adb get-state) -ne 'device') { Stop-Check 'phone not found: connect USB, allow USB debugging' }
if (-not ((& $adb shell "su -c id") -match 'uid=0')) { Stop-Check 'no root: allow Shell in BakaSU' }
$slot = ("" + (& $adb shell getprop ro.boot.slot_suffix)).Trim()
if ($slot -ne '_a' -and $slot -ne '_b') { Stop-Check "unknown slot: $slot" }
if ($slot -eq '_a') { $other = '_b' } else { $other = '_a' }
Say ("phone slot: {0}  kernel: {1}" -f $slot, ("" + (& $adb shell uname -r)).Trim())
function Remote($cmd) { $o = "" + (& $adb shell "su -c '$cmd'"); if ($o -match '[0-9a-f]{32}') { $Matches[0] } else { 'error' } }

Say ''
Say '== boot images: 3.6.1 file against both slots of the phone'
foreach ($n in 'boot', 'init_boot', 'vendor_boot', 'dtbo', 'vbmeta', 'vbmeta_system', 'recovery') {
  $f = Join-Path $img "$n.img"
  if (-not (Test-Path -LiteralPath $f)) { Say ("{0,-14} not in the folder" -f $n); continue }
  $len = (Get-Item -LiteralPath $f).Length
  $m = Md5 $f
  $cur = Remote "head -c $len /dev/block/by-name/$n$slot | md5sum"
  $oth = Remote "head -c $len /dev/block/by-name/$n$other | md5sum"
  if ($cur -eq $m) { $v = "SAME as slot $slot" } elseif ($oth -eq $m) { $v = "differs from $slot, SAME as $other" } else { $v = 'DIFFERENT from both' }
  Say ("{0,-14} {1}  {2}  {3}" -f $n, $m, $len, $v)
  Say ("{0,-14} phone {1}: {2}   {3}: {4}" -f '', $slot, $cur, $other, $oth)
}
$ib = Join-Path $img 'init_boot.img'
if (Test-Path -LiteralPath $ib) {
  if ((Md5 $ib) -eq 'b0e57e559f945b9e576a845c208ece48') { Say 'init_boot: stock, unchanged since 3.3' } else { Say 'init_boot: NOT the same file as stock 3.3' }
}

Say ''
Say '== partitions inside super: phone (3.4 now) against 3.6.1'
$super = @(
  @('vendor', 'fb05c87f131da73f911bee225acc0209'), @('vendor_dlkm', 'a4a3ce12b8507356471bd9f3d312212c'),
  @('system_dlkm', '0424b1b165549fece482f13994ec7a6f'), @('system', '4049bb97467adeb259680eb014684017'),
  @('mi_ext', 'e3deb21e40c5df2d1cb888f4650254bf'), @('mi_product', '9cdc3d27c4ee5e6f580b9922a15e0355')
)
foreach ($p in $super) {
  $cur = Remote "md5sum /dev/block/mapper/$($p[0])$slot"
  if ($cur -eq $p[1]) { $v = 'SAME' } else { $v = "CHANGED (phone $cur)" }
  Say ("{0,-14} {1}" -f $p[0], $v)
}
Say ''
Say 'DONE. Nothing was written to the phone.' 'Green'
Done 0
