# [4.0] Report for a freshly unpacked port (run in the Kitchen project folder,
# after super -> images and product / system_ext / odm -> folders).
# Only reads; writes report.txt next to the folders.
$r = @('== md5')
foreach ($k in 'system_ext\priv-app\Settings\Settings.apk','system_ext\app\PowerKeeper\PowerKeeper.apk','system_ext\priv-app\Helper\Helper.apk','product\priv-app\MISettings\MISettings.apk','product\app\MIUISystemUIPlugin\MIUISystemUIPlugin.apk','product\etc\device_features\popsicle.xml','product\etc\build.prop','odm\etc\audio_policy_engine_stream_volumes_mi.xml') { if (Test-Path $k) { $r += ((Get-FileHash $k -Algorithm MD5).Hash.ToLower() + '  ' + $k) } else { $r += ('MISSING  ' + $k) } }
$r += '== debloat'
foreach ($k in 'product\app\Gmail2','product\app\Maps','product\app\Photos','product\app\YTMusic','product\app\Meet','product\app\Drive','product\app\Videos','product\app\talkback','product\app\SwitchAccess','product\priv-app\FamilyLinkParentalControls','product\priv-app\GoogleRestore','product\priv-app\PersonalSafety','product\pangu\system\app\facebook-appmanager','product\pangu\system\priv-app\facebook-services','product\app\YouTube','product\app\Chrome64','product\priv-app\LinkToWindows','product\app\MiSightServiceGlobal','product\media\wallpaper\wallpaper_group','system_ext\app\MiSightService') { if (Test-Path $k) { $r += ('present  ' + $k) } else { $r += ('ABSENT   ' + $k) } }
$r += '== images'
Get-ChildItem *.img -Exclude super* | ForEach-Object { $r += ('{0,-22} {1}' -f $_.Name, $_.Length) }
$r += '== folders'
foreach ($p in 'product','system_ext') { $fl = Get-ChildItem $p -Recurse -Force -File -ErrorAction SilentlyContinue; $k4 = ($fl | ForEach-Object { [math]::Ceiling($_.Length / 4096) } | Measure-Object -Sum).Sum * 4096; $r += ('{0} files={1} dirs={2} in4k={3}' -f $p, $fl.Count, (Get-ChildItem $p -Recurse -Force -Directory -ErrorAction SilentlyContinue).Count, $k4) }
$r += '== symlinks'
Get-ChildItem system_ext,product,odm -Recurse -Force -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 2048 } | ForEach-Object { $b = [IO.File]::ReadAllBytes($_.FullName); if ($b.Length -ge 12 -and [Text.Encoding]::ASCII.GetString($b,0,10) -eq '!<symlink>') { $r += ($_.FullName.Substring($PWD.Path.Length+1) + ' -> ' + [Text.Encoding]::Unicode.GetString($b,12,$b.Length-12).TrimEnd([char]0) + ' [' + $_.Attributes + ']') } }
$r | Out-File report.txt -Encoding utf8
"lines: $($r.Count)"
