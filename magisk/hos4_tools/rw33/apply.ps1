# [4.0] RW build of port 3.3: put our mods into the unpacked Kitchen project and remove the debloat list.
# Run INSIDE the Kitchen project folder (where the product, system_ext, odm folders are):
#   powershell -ExecutionPolicy Bypass -File <folder of this script>\apply.ps1
# Checks everything first; changes nothing if any file is not the expected one. Writes apply_report.txt.
$Src = $PSScriptRoot
function MD5($p) { if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p -Algorithm MD5).Hash.ToLower() } else { 'missing' } }
# path in project | stock md5 (3.3 = 3.0) | our md5
$files = @(
  @('system_ext\priv-app\Settings\Settings.apk',           '9380569b16594145221a1b31264b0a07','7bd0237c34c5375ef8b390465d09f662'),
  @('system_ext\app\PowerKeeper\PowerKeeper.apk',          'b3c8cdeed7525a45fb7991ce847b756d','95e85998a4cd2c4bfa05e7bae6781854'),
  @('product\priv-app\MISettings\MISettings.apk',          '6861633d8628a45f492ff35430e84c76','107448df7ffadd9e6b9e1cab84882c12'),
  @('product\app\MIUISystemUIPlugin\MIUISystemUIPlugin.apk','911dd461e675d81d2f7d4f5953585f3e','442d79f2c8327526fa9b3997c2f60ffb'),
  @('product\etc\device_features\popsicle.xml',            'd3fb79c4947384e07d8d577507f55a91','535d757b38a5a3760f0d117f9efc94e7'),
  @('product\etc\build.prop',                              'df41806eaf77c8f5fd3222e1cde945b5','3d6458b9e7da5eec067446fcdfdd82ba'),
  @('odm\etc\audio_policy_engine_stream_volumes_mi.xml',   '5828292ff6c33c9976a5fde13e3081da','f8ef355ae45dd74e3904a90ffb3d18b2'),
  @('odm\etc\camera\popsicle\bokehsettings.json',          '034b458b0a7b3d59aaafc65dbc54023d','81b4eb8586912013be1e05b6fd95bb14')
)
$del = @(
  'system_ext\app\PowerKeeper\oat', 'product\priv-app\MISettings\oat',
  'system_ext\app\MiSightService', 'product\app\MiSightServiceGlobal',
  'product\app\Gmail2','product\app\Maps','product\app\Photos','product\app\Meet','product\app\Drive','product\app\Videos',
  'product\app\talkback','product\app\SwitchAccess','product\app\Chrome64',
  'product\priv-app\FamilyLinkParentalControls','product\priv-app\GoogleRestore','product\priv-app\PersonalSafety','product\priv-app\LinkToWindows',
  'product\pangu\system\app\facebook-appmanager','product\pangu\system\priv-app\facebook-services',
  'product\media\wallpaper\wallpaper_group'
)
$log = @('== check'); $bad = 0
foreach ($d in 'product','system_ext','odm') { if (-not (Test-Path -LiteralPath $d)) { $log += "NO FOLDER $d (run inside the project folder, unpack product/system_ext/odm first)"; $bad++ } }
foreach ($f in $files) {
  $m = MD5 $f[0]; $s = MD5 (Join-Path $Src $f[0])
  if ($s -ne $f[2]) { $log += "BAD FILE IN ZIP  $($f[0])"; $bad++ }
  elseif ($m -eq $f[1]) { $log += "stock -> mod   $($f[0])" }
  elseif ($m -eq $f[2]) { $log += "already mod    $($f[0])" }
  else { $log += "UNKNOWN $m  $($f[0])"; $bad++ }
}
if ($bad -gt 0) { $log += 'STOPPED: nothing was changed.'; $log | Out-File apply_report.txt -Encoding utf8; $log; exit 1 }
$log += '== copy'
foreach ($f in $files) { Copy-Item -LiteralPath (Join-Path $Src $f[0]) -Destination $f[0] -Force; $log += "copied  $($f[0])" }
$log += '== delete'
foreach ($d in $del) { if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force; $log += "deleted $d" } else { $log += "absent  $d" } }
$log += '== verify'
foreach ($f in $files) { $m = MD5 $f[0]; $log += ('{0}  {1}' -f $(if ($m -eq $f[2]) {'OK '} else {"ERR $m"}), $f[0]) }
$log += '== folders after'
foreach ($p in 'product','system_ext') {
  $fl = Get-ChildItem $p -Recurse -Force -File -ErrorAction SilentlyContinue
  $k4 = ($fl | ForEach-Object { [math]::Ceiling($_.Length / 4096) } | Measure-Object -Sum).Sum * 4096
  $log += ('{0} files={1} dirs={2} in4k={3}' -f $p, $fl.Count, (Get-ChildItem $p -Recurse -Force -Directory -ErrorAction SilentlyContinue).Count, $k4)
}
$log += 'DONE'
$log | Out-File apply_report.txt -Encoding utf8
$log
