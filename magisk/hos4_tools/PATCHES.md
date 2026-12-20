# [4.0] Xiaomi 17 Pro Max (popsicle) — what every modded file changes

Base: port 4.0.7.0 (18 Pro Max) + kernel/modem/vendor 4.0.8.0 (17 Pro Max).
Stock md5 of that base and the md5 of every build are in `../TRACKER_17PROMAX.md`.
Tools: smali/baksmali 2.5.2, `/tmp/swap_entry.py`-style surgical zip-entry swap
(only the changed entry is replaced; the following entries are shifted by a multiple of
16384 so stored `.so` (16 KB) and `resources.arsc` (4 B) stay aligned; the original
signature block is kept — system apps on this ROM are not signature-verified at boot).

Every build is checked by baksmali-diffing old vs new dex: only the patched methods may differ.

## Settings.apk (`/system_ext/priv-app/Settings/`) — v8
1. **Icons in "Additional settings" + Wi-Fi "Saved networks" = stock detailed screen** —
   `../hyperos_settings_icons` (Go patcher; resources.arsc + 3 xml).
2. **4th AI item ("AI image enhancement")** — `isAiSupport()` forced true
   (stock also requires `com.miui.gallery.SCREEN_AI_MODE=support` in the Gallery manifest).
3. **Battery card with real capacity** — new class (classes3, package
   `com.android.settings.device`, any name without old-ROM words) with
   `static String value(Context)`: reads `/sys/class/power_supply/battery/charge_full` and
   `charge_full_design`, converts µAh→mAh when ≥ 100000, returns e.g. `7421 mAh (99%)`.
   `DeviceBasicInfoPresenter.initData`: index 1 (battery) value = that class' result
   (instead of `MiuiUtils.ShowMiCharge`); after `:cond_138` a battery card is created if the
   slot is empty (title `R$string.device_battery`, icon `ICON_MAP[1]`, index 1).
4. **Full specs on "Details and specs"** — `DeviceBasicInfoPresenter.showGridView`
   (5 args, `.registers 7`), first lines:
   ```
   const-string p2, "<JSON>"
   const-string p3, ""
   ```
   JSON (json.dumps ensure_ascii, then smali-escape `\` and `"`):
   `{"BasicInfoToggle":1,"BasicItems":[
     {"Index":0,"Title":"Процессор","Summary":"Snapdragon 8 Elite Gen 5"},
     {"Index":1,"Title":"Батарея","Summary":"7500 мА·ч"},
     {"Index":2,"Title":"Камера","Summary":"50 Мп + 50 Мп + 50 Мп\nФронтальная 50 Мп"},
     {"Index":3,"Title":"Экран","Summary":"6,9\" LTPO AMOLED, 120 Гц"},
     {"Index":4,"Title":"Разрешение","Summary":"2608 × 1200\nЗадний экран 976 × 596"},
     {"Index":5,"Title":"Оперативная память","Summary":""}]}`
   Index map: 0 CPU, 1 battery, 2 camera (value = `camera_rear` "Основная %s"), 3 screen,
   4 resolution, 5 RAM (value computed locally), 6 model (NOT in INDEX_MAP — never send it),
   7 security chip. The server sends nothing for this port, so without this only RAM+CPU show.
5. **Replaceable top picture in "About phone"** — `MiuiVersionCard.setLogoBlur`
   (the port sets `R$drawable.main_logo`, 640×640, ImageView 192 dp, FIT_CENTER).
   `.registers 5` → `.registers 10` (p0 = v9), after `setImageResource(main_logo)`:
   if `/product/media/about_logo.png` is readable → decode bounds, `inSampleSize` doubles
   until the longer side ≤ 1024, decode, `setImageBitmap`; whole block in
   `try/catch Throwable` → on any error the port logo stays.

## PowerKeeper.apk (`/system_ext/app/PowerKeeper/`) — v6
Scripted: `../hos_hz/build.py` (`patch_powerkeeper_smali`). v6 adds `instant_table_sync`: a ContentObserver on
`highRefreshRateTable` reloads the table into `mCustomApps` after every change (switch works at once),
the 5 seeding inserts of Xiaomi's default 60 Hz apps are removed. v5:
merged top-app map (every app below 120 Hz is uncapped except camera / in-call / phone /
telecom), cloud video lists neutralised in `getPkgCookie`, `notifySFIChange` and the
fps-setting checks of `onForegroundChanged` (YouTube stayed 60 Hz because of `mVideoApps`),
and `force_custom_switch`: `parseCustomModeSwitchFromDb` always uses
`{"fucSwitch":"true"}` → `Settings.System custom_mode_switch=true` → MISettings shows the
"High refresh rate apps" list even after a format (popsicle is not in `mCustomFpsDeviceArray`).

## MISettings.apk (`/product/priv-app/MISettings/`)
Scripted in the same `build.py` (refresh-rate fragment: the list item in smart mode).

## MIUISystemUIPlugin.apk (`/product/app/MIUISystemUIPlugin/`) — power menu
Sources: `plugin_patches/` (smali of the new classes and patched methods, icons, resource values).
Neither framework has `IStatusBarService.reboot(int)`; recovery / fastboot go through the
plugin process (uid system, REBOOT permission):
* `MiuiGlobalActionsDialog.doReboot`: intent flags `0x10000020`; starts a new thread running
  a small Runnable class (`(Context, Intent)`): acquires the unstable client of
  `miui.systemui.plugin.provider.bugreport` (wakes the plugin process), sends an empty
  broadcast to `androidx.profileinstaller.ProfileInstallReceiver`, then sends the reboot
  intent at 0 / 0.6 / 1.5 / 2.5 s (fix for "black screen after idle").
* Receiver: `PowerMenuRebootReceiver`, registered dynamically in `PluginApplication.onCreate`,
  action `miui.systemui.plugin.POWERMENU_REBOOT`.
* Labels (user rule — never shorten): «Без звука», «Полёт», «Fastboot»,
  «Режим\nвосстановления» (two lines, centred).
  `SliderView.createTextElement`: split by `\n`; width = ceil(max measureText of lines);
  height = ceil(bottom − top) × lines.
* `slider_margin_end` dimen (entry 0xbf5) = 40 dp.
* Current build **v4 `88d4face`** (versionCode 183025702) = power menu on the author's plugin
  update (b2caad61, versionCode 183025701) + Dynamic Island:
  * higher: `DynamicIslandBaseContentView.calculateBigIslandY()` → new `hosLift(I)I` subtracts
    `Settings.System hos_island_offset` dp from `islandViewMarginTop` (unset = 4, 0 = stock);
  * no OLED anti-burn-in shift for the island: `AvoidScreenBurnInHelper
    .updateViewForAvoidingScreenBurnIn` → new `hosBurn(View, I)Z`; `Settings.System
    hos_island_burn` unset/0 = island stays, 1 = stock shift.
  Details: `plugin_patches/README.md`.

## MiuiSystemUI.apk (`/system_ext/priv-app/MiuiSystemUI/`) — status bar icons higher
`../hos_bake/sui_patch.py`: dimen `status_bar_padding_bottom` (0x7f071935, one default entry,
used by status_bar / keyguard_status_bar / privacy_flares layouts) 0dp → 20dp (icons ≈10 dp
higher). resources.arsc is STORED, so it is 3 in-place 4-byte writes: the value, the CRC-32 in
the local header and in the central directory; dex, size and signature block unchanged
(oat/vdex stay valid). 3.3 eb9616fe → 233909a0, 3.4 c2be3657 → 51f81102.

## Small files
* `/product/etc/device_features/popsicle.xml`: three bools for SR / AI / AI HDR
  (`support_screen_enhance_engine`, `support_AI_display`, …) = true.
* `/product/etc/build.prop`: `debug.config.media.video.ais.support=true`,
  `debug.config.media.video.frc.support=true`.
* `/odm/etc/camera/popsicle/bokehsettings.json`: `stylizationTypeMask` 6 → 14 in the back and wide
  sections (front 0 untouched) → third camera style ORIG. Module: `../hos_cam_orig/`.
* `/odm/etc/audio_policy_engine_stream_volumes_mi.xml`: user's EU-unlocked curves
  (md5 f8ef355a…); odm must be rebuilt as EROFS lz4hc (max level) — it came out smaller.
* `/system_ext/priv-app/Helper/Helper.apk`: the port author's toolbox (just replaced).

## Image build (Windows, Kitchen) — pitfalls
* product / system_ext → ext4 with an explicit size (Kitchen "Auto" is ~2 MB short):
  `make_ext4fs -J -T <t> -S config\<p>_file_contexts -l <size> -C config\<p>_fs_config -L <p> -a /<p> <p>.img <p>`
  size ≈ (in4k + 4096·dirs + ~10 MiB) / (1 − 1/64) + free space wanted.
* super: `lpmake --metadata-size 65536 --super-name super --metadata-slots 3 --virtual-ab
  --device super:13421772800 --group qti_dynamic_partitions_a:13421772800
  --group qti_dynamic_partitions_b:13421772800` + per partition
  `--partition <p>_a:none:<size>:qti_dynamic_partitions_a --image <p>_a=<p>.img
  --partition <p>_b:none:0:qti_dynamic_partitions_b`, `--sparse`.
* **Symlinks**: Kitchen on Windows stores links as small "!<symlink>" text files; the ext4
  build keeps them as files → SystemUI crashes on video (libMiMainColor.so), com.qti.phone
  crash-loops (ims libSurfaceUtil_jni.so), BT extension / WFD / QNN libs broken.
  List them with `report.ps1`, then `build_recovery.py all --links …` and flash that zip
  right after the super, before the first boot.
* vbmeta: flash the author's image WITHOUT `--disable-verity/--disable-verification`
  (with the flags this bootloader loops into fastboot).
* Setup wizard after a format hangs on a white screen (GoogleRestore removed) → go through
  it in airplane mode.
