# [4.0] Build product.img, system_ext.img (ext4 RW), odm.img (EROFS) and super_new.img from the
# unpacked 3.6.1 project. Lives in the project folder. Flashes NOTHING. Writes build_report.txt.
Set-Location -LiteralPath $PSScriptRoot
$root = (Get-Location).Path
$log = @()
function Say($t, $c = 'Gray') { Write-Host $t -ForegroundColor $c; $script:log += $t }
function Done($code) { $script:log | Out-File -LiteralPath (Join-Path $root 'build_report.txt') -Encoding utf8; Write-Host ''; Read-Host 'Press Enter to close'; exit $code }
function Stop-Build($t) { Say "STOPPED: $t" 'Red'; Done 1 }
function Md5($p) { if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p -Algorithm MD5).Hash.ToLower() } else { 'missing' } }
$SUPER = [int64]13421772800
$stamp = '1798822800'

Say '== 1/7 project folder'
foreach ($d in 'product', 'system_ext', 'odm') {
  if (-not (Test-Path -LiteralPath $d)) { Stop-Build "no folder $d (put build361 into the project folder)" }
  foreach ($c in "config\${d}_fs_config", "config\${d}_file_contexts") { if (-not (Test-Path -LiteralPath $c)) { Stop-Build "no file $c" } }
}
Say 'ok'

Say '== 2/7 mods are in place'
$mods = @(
  @('system_ext\priv-app\Settings\Settings.apk',             'f2ce4a2af9a489cb746f3693ce0f36fb'),
  @('system_ext\app\PowerKeeper\PowerKeeper.apk',            '95e85998a4cd2c4bfa05e7bae6781854'),
  @('product\priv-app\MISettings\MISettings.apk',            '107448df7ffadd9e6b9e1cab84882c12'),
  @('product\app\MIUISystemUIPlugin\MIUISystemUIPlugin.apk', '88d4face45ea022c11268a75749db8b7'),
  @('product\overlay\DevicesOverlay.apk',                    '16574e1102f311de53fc2fcea9ad4215'),
  @('product\etc\device_features\popsicle.xml',              '535d757b38a5a3760f0d117f9efc94e7'),
  @('product\etc\build.prop',                                'add20812635a4ac2f61d39cb7444f581'),
  @('odm\etc\audio_policy_engine_stream_volumes_mi.xml',     'f8ef355ae45dd74e3904a90ffb3d18b2'),
  @('odm\etc\camera\popsicle\bokehsettings.json',            '81b4eb8586912013be1e05b6fd95bb14')
)
foreach ($f in $mods) { if ((Md5 $f[0]) -ne $f[1]) { Stop-Build "$($f[0]) is not our mod (run apply361.cmd first)" } }
Say 'ok, 9 of 9'

Say '== 3/7 unchanged images'
$keep = @(
  @('system.img',      '4049bb97467adeb259680eb014684017'),
  @('vendor.img',      'fb05c87f131da73f911bee225acc0209'),
  @('vendor_dlkm.img', 'a4a3ce12b8507356471bd9f3d312212c'),
  @('system_dlkm.img', '0424b1b165549fece482f13994ec7a6f'),
  @('mi_ext.img',      'e3deb21e40c5df2d1cb888f4650254bf'),
  @('mi_product.img',  '9cdc3d27c4ee5e6f580b9922a15e0355')
)
foreach ($f in $keep) { if ((Md5 $f[0]) -ne $f[1]) { Stop-Build "$($f[0]) is missing or differs from 3.6.1" } }
Say 'ok, 6 of 6'

Say '== 4/7 links, tools, disk space'
foreach ($d in 'system_ext', 'odm') {
  Get-ChildItem $d -Recurse -Force -File | Where-Object { $_.Length -ge 12 -and $_.Length -lt 2048 } | ForEach-Object {
    $b = [IO.File]::ReadAllBytes($_.FullName)
    if ([Text.Encoding]::ASCII.GetString($b, 0, 10) -eq '!<symlink>' -and -not ($_.Attributes -band [IO.FileAttributes]::System)) { Stop-Build "link without System attribute: $($_.FullName)" }
  }
}
$places = @("$env:USERPROFILE\Desktop", "$env:USERPROFILE\Downloads", 'D:\') | Where-Object { Test-Path -LiteralPath $_ }
$mk = (Get-ChildItem $places -Recurse -Filter make_ext4fs.exe -ErrorAction SilentlyContinue | Where-Object { $_.FullName -like '*AMD64*' } | Select-Object -First 1).FullName
if (-not $mk) { Stop-Build 'make_ext4fs.exe of MIO-KITCHEN not found on Desktop, Downloads or D:\' }
$bin = Split-Path $mk
$mkfs = Join-Path $bin 'mkfs.erofs.exe'
$lp = Join-Path $bin 'lpmake.exe'
foreach ($t in $mkfs, $lp) { if (-not (Test-Path -LiteralPath $t)) { Stop-Build "tool not found: $t" } }
Say "tools: $bin"
$have = (Get-Item -LiteralPath $root).PSDrive.Free
foreach ($o in 'product.img', 'system_ext.img', 'odm.img', 'super_new.img') { if (Test-Path -LiteralPath $o) { $have += (Get-Item -LiteralPath $o).Length } }
Say ('free space for the output: {0:N1} GB' -f ($have / 1e9))
if ($have -lt 25e9) { Stop-Build 'less than 25 GB free on this disk' }

$start = (Get-Date).AddSeconds(-5)
function Check-Out($name, $size) {
  if ($LASTEXITCODE -ne 0) { Stop-Build "$name failed, exit $LASTEXITCODE" }
  if (-not (Test-Path -LiteralPath $name)) { Stop-Build "$name was not created" }
  $i = Get-Item -LiteralPath $name
  if ($i.LastWriteTime -lt $start) { Stop-Build "$name is an old file, not rebuilt" }
  if ($size -and $i.Length -ne $size) { Stop-Build "$name size $($i.Length), expected $size" }
  Say ('ok  {0}  {1}' -f $name, $i.Length) 'Green'
}

Say '== 5/7 product and system_ext (ext4)'
& $mk -J -T $stamp -S config\product_file_contexts -l 5452595200 -C config\product_fs_config -L product -a /product product.img product
Check-Out 'product.img' 5452595200
& $mk -J -T $stamp -S config\system_ext_file_contexts -l 1394606080 -C config\system_ext_fs_config -L system_ext -a /system_ext system_ext.img system_ext
Check-Out 'system_ext.img' 1394606080

Say '== 6/7 odm (EROFS lz4hc 9, as MIO-KITCHEN does it; takes a few minutes)'
$r = $root -replace '\\', '/'
& $mkfs '-zlz4hc,9' '-T' $stamp '--mount-point=/odm' "--product-out=$r" "--fs-config-file=$r/config/odm_fs_config" "--file-contexts=$r/config/odm_file_contexts" "$r/odm.img" "$r/odm/"
Check-Out 'odm.img' 0
$odm = (Get-Item odm.img).Length
if ($odm -lt 3000000000) { Stop-Build "odm.img is too small ($odm), something is wrong" }

Say '== 7/7 super'
$parts = 'system', 'system_ext', 'product', 'vendor', 'odm', 'mi_ext', 'mi_product', 'vendor_dlkm', 'system_dlkm'
$total = [int64]0
foreach ($p in $parts) { $total += [int64]([math]::Ceiling((Get-Item "$p.img").Length / 1MB) * 1MB) }
$margin = $SUPER - 4MB - $total
Say ('images {0}, margin in super {1:N0} MB' -f $total, ($margin / 1MB))
if ($margin -lt 0) { Stop-Build 'images do not fit into super' }
$a = @('--metadata-size', '65536', '--super-name', 'super', '--metadata-slots', '3', '--virtual-ab', '--device', "super:$SUPER", '--group', "qti_dynamic_partitions_a:$SUPER", '--group', "qti_dynamic_partitions_b:$SUPER")
foreach ($p in $parts) { $s = (Get-Item "$p.img").Length; $a += '--partition', "${p}_a:none:${s}:qti_dynamic_partitions_a", '--image', "${p}_a=$p.img", '--partition', "${p}_b:none:0:qti_dynamic_partitions_b" }
$a += '--sparse', '--output', 'super_new.img'
Write-Host 'lines "Invalid sparse file format at header magic" are normal'
& $lp $a
Check-Out 'super_new.img' 0
Say 'DONE. Nothing was flashed.' 'Green'
Done 0
