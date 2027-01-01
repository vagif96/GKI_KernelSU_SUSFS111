# [4.0] Read-only check of the unpacked 3.6.1 project. It only writes check361.txt next to itself.
$ErrorActionPreference = 'SilentlyContinue'
Set-Location -LiteralPath $PSScriptRoot
$root = (Get-Location).Path
function Md5($p) { (Get-FileHash -LiteralPath $p -Algorithm MD5).Hash.ToLower() }
if (-not ((Test-Path product) -and (Test-Path system_ext) -and (Test-Path odm))) {
  Write-Host 'WRONG FOLDER: put these files where the product, system_ext and odm folders are.' -ForegroundColor Red
  Read-Host 'Press Enter to close'; exit 1
}
$r = @()

Write-Host '1/6 mod-related files...'
$r += '== files'
Get-ChildItem product, system_ext, odm -Recurse -Force -File |
  Where-Object { $_.Name -match '(Plugin|SystemUI|Camera|Toolbox|Helper)[^\\]*\.apk$|bokehsettings|DevicesOverlay' } |
  ForEach-Object { $r += ('{0}  {1}  {2}' -f (Md5 $_.FullName), $_.Length, $_.FullName.Substring($root.Length + 1)) }

Write-Host '2/6 images (a minute or two)...'
$r += '== images'
Get-ChildItem -File -Filter *.img | Where-Object { $_.Name -notlike 'super*' } |
  ForEach-Object { $r += ('{0}  {1}  {2}' -f (Md5 $_.FullName), $_.Length, $_.Name) }

Write-Host '3/6 folder sizes...'
$r += '== folders'
foreach ($p in 'product', 'system_ext', 'odm') {
  $fl = @(Get-ChildItem $p -Recurse -Force -File)
  $k4 = ($fl | ForEach-Object { [math]::Ceiling($_.Length / 4096) } | Measure-Object -Sum).Sum * 4096
  $r += ('{0} files={1} dirs={2} in4k={3}' -f $p, $fl.Count, @(Get-ChildItem $p -Recurse -Force -Directory).Count, $k4)
}

Write-Host '4/6 apps...'
$r += '== apps'
foreach ($p in 'product\app', 'product\priv-app', 'product\data-app', 'system_ext\app', 'system_ext\priv-app') {
  if (Test-Path $p) { $r += ($p + ': ' + ((Get-ChildItem $p -Directory -Force | ForEach-Object { $_.Name }) -join ' ')) }
}
$r += '== debloat'
$del = 'system_ext\app\MiSightService', 'product\app\MiSightServiceGlobal', 'product\app\Gmail2', 'product\app\Maps',
  'product\app\Photos', 'product\app\Meet', 'product\app\Drive', 'product\app\Videos', 'product\app\talkback',
  'product\app\SwitchAccess', 'product\app\Chrome64', 'product\priv-app\FamilyLinkParentalControls',
  'product\priv-app\GoogleRestore', 'product\priv-app\PersonalSafety', 'product\priv-app\LinkToWindows',
  'product\pangu\system\app\facebook-appmanager', 'product\pangu\system\priv-app\facebook-services',
  'product\media\wallpaper\wallpaper_group'
foreach ($k in $del) { if (Test-Path $k) { $r += ('present  ' + $k) } else { $r += ('ABSENT   ' + $k) } }

Write-Host '5/6 links...'
$r += '== symlinks'
Get-ChildItem system_ext, product, odm -Recurse -Force -File | Where-Object { $_.Length -lt 2048 } | ForEach-Object {
  $b = [IO.File]::ReadAllBytes($_.FullName)
  if ($b.Length -ge 12 -and [Text.Encoding]::ASCII.GetString($b, 0, 10) -eq '!<symlink>') {
    $t = [Text.Encoding]::Unicode.GetString($b, 12, $b.Length - 12).TrimEnd([char]0)
    $r += ($_.FullName.Substring($root.Length + 1) + ' -> ' + $t + ' [' + $_.Attributes + ']')
  }
}

Write-Host '6/6 boot images of the full firmware...'
$r += '== boot'
$dirs = @(Get-ChildItem -LiteralPath (Split-Path $root -Parent) -Recurse -File -Filter 'init_boot*.img' |
  ForEach-Object { $_.DirectoryName } | Sort-Object -Unique)
foreach ($d in $dirs) {
  $r += ('-- ' + $d)
  Get-ChildItem -LiteralPath $d -File -Filter *.img |
    Where-Object { $_.Name -match '^(boot|init_boot|vendor_boot|dtbo|vbmeta|vbmeta_system|recovery)(_ksu[^.]*|_[ab])?\.img$' } |
    ForEach-Object { $r += ('{0}  {1}  {2}  {3}' -f (Md5 $_.FullName), $_.Length, $_.LastWriteTime.ToString('dd.MM.yy'), $_.Name) }
}
if ($dirs.Count -eq 0) { $r += 'none found' }

$r | Out-File -LiteralPath (Join-Path $root 'check361.txt') -Encoding utf8
Write-Host ''
Write-Host ('DONE: ' + (Join-Path $root 'check361.txt')) -ForegroundColor Green
if ($dirs.Count -eq 0) { Write-Host 'Boot images not found: copy the "images" folder of the full firmware next to the project folder and run again.' -ForegroundColor Yellow }
Read-Host 'Press Enter to close'
