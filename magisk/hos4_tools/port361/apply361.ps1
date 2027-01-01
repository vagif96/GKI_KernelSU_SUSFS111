# [4.0] 3.6.1: put our mods into the unpacked Kitchen project and remove the debloat list.
# Lives in the project folder (next to product, system_ext, odm); files come from .\mods361
# Checks everything first and changes nothing if any file is not the expected one. Writes apply_report.txt.
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$Src = Join-Path $PSScriptRoot 'mods361'
function Md5($p) { if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p -Algorithm MD5).Hash.ToLower() } else { 'missing' } }
function Finish($code) { $log | Out-File -LiteralPath apply_report.txt -Encoding utf8; $log | ForEach-Object { Write-Host $_ }; Write-Host ''; Read-Host 'Press Enter to close'; exit $code }
# path | stock 3.6.1 md5 | our md5
$files = @(
  @('system_ext\priv-app\Settings\Settings.apk',             '7d47ff8b4d4beb51c7a4a99dc65e5350','f2ce4a2af9a489cb746f3693ce0f36fb'),
  @('system_ext\app\PowerKeeper\PowerKeeper.apk',            'b3c8cdeed7525a45fb7991ce847b756d','95e85998a4cd2c4bfa05e7bae6781854'),
  @('product\priv-app\MISettings\MISettings.apk',            '6861633d8628a45f492ff35430e84c76','107448df7ffadd9e6b9e1cab84882c12'),
  @('product\app\MIUISystemUIPlugin\MIUISystemUIPlugin.apk', '911dd461e675d81d2f7d4f5953585f3e','88d4face45ea022c11268a75749db8b7'),
  @('product\overlay\DevicesOverlay.apk',                    'aba17c9825aef4f0756c15ce554d5da4','16574e1102f311de53fc2fcea9ad4215'),
  @('product\etc\device_features\popsicle.xml',              'd3fb79c4947384e07d8d577507f55a91','535d757b38a5a3760f0d117f9efc94e7'),
  @('product\etc\build.prop',                                '8800e12710dc16a88df5013771bbbe02','add20812635a4ac2f61d39cb7444f581'),
  @('odm\etc\audio_policy_engine_stream_volumes_mi.xml',     '5828292ff6c33c9976a5fde13e3081da','f8ef355ae45dd74e3904a90ffb3d18b2'),
  @('odm\etc\camera\popsicle\bokehsettings.json',            '034b458b0a7b3d59aaafc65dbc54023d','81b4eb8586912013be1e05b6fd95bb14')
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
foreach ($d in 'product','system_ext','odm') { if (-not (Test-Path -LiteralPath $d)) { $log += "NO FOLDER $d (extract the zip into the project folder)"; $bad++ } }
if ($bad -eq 0) {
  foreach ($f in $files) {
    $m = Md5 $f[0]; $s = Md5 (Join-Path $Src $f[0])
    if ($s -ne $f[2]) { $log += "BAD FILE IN ZIP  $($f[0])"; $bad++ }
    elseif ($m -eq $f[1]) { $log += "stock -> mod   $($f[0])" }
    elseif ($m -eq $f[2]) { $log += "already mod    $($f[0])" }
    else { $log += "UNKNOWN $m  $($f[0])"; $bad++ }
  }
}
if ($bad -gt 0) { $log += 'STOPPED: nothing was changed.'; Finish 1 }
try {
  $log += '== copy'
  foreach ($f in $files) { Copy-Item -LiteralPath (Join-Path $Src $f[0]) -Destination $f[0] -Force; $log += "copied  $($f[0])" }
  $log += '== delete'
  foreach ($d in $del) { if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force; $log += "deleted $d" } else { $log += "absent  $d" } }
} catch {
  $log += "ERROR: $($_.Exception.Message)"
  $log += 'Close MIO-KITCHEN and any window showing these folders, then run again.'
  Finish 1
}
$log += '== verify'
foreach ($f in $files) { $m = Md5 $f[0]; if ($m -eq $f[2]) { $log += "OK   $($f[0])" } else { $log += "ERR $m  $($f[0])"; $bad++ } }
$log += '== folders after'
foreach ($p in 'product','system_ext') {
  $fl = @(Get-ChildItem $p -Recurse -Force -File)
  $k4 = ($fl | ForEach-Object { [math]::Ceiling($_.Length / 4096) } | Measure-Object -Sum).Sum * 4096
  $log += ('{0} files={1} dirs={2} in4k={3}' -f $p, $fl.Count, @(Get-ChildItem $p -Recurse -Force -Directory).Count, $k4)
}
if ($bad -eq 0) { $log += 'DONE' } else { $log += 'FAILED' }
Finish 0
