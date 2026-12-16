# Power menu (MIUISystemUIPlugin.apk) — patch sources

Taken from our working build `442d79f2c8327526fa9b3997c2f60ffb`
(stock it was made from: `911dd461e675d81d2f7d4f5953585f3e`, plugin 18.3.2.57.0).
What the patch does is described in `../PATCHES.md` (section MIUISystemUIPlugin).

The helper class was renamed to `HosRebootTask` (and its log / wake strings to `hos…`)
for future builds; the APK on the phone still has the old internal name — same code.

## Files
* `smali/HosRebootTask.smali` — new class, `Runnable(Context, Intent)`: wakes the plugin
  process (provider `miui.systemui.plugin.provider.bugreport` + empty broadcast to
  `androidx.profileinstaller.ProfileInstallReceiver`), then sends the reboot intent at
  0 / 0.6 / 1.5 / 2.5 s.
* `smali/PowerMenuRebootReceiver.smali` — new class, action `miui.systemui.plugin.POWERMENU_REBOOT`.
* `smali/PluginApplication.smali` — whole class: `onCreate` registers the receiver.
* `smali/MiuiGlobalActionsDialog.methods.smali` — patched `doReboot(I)V`
  (recovery / fastboot → intent flags `0x10000020` → `new Thread(new HosRebootTask(ctx, intent)).start()`).
* `smali/SliderView.createTextElement.smali` — two-line labels: split by `\n`,
  width = ceil(max measureText), height = ceil(bottom − top) × lines.
* `res/drawable/pm_ic_*.xml` — 10 compiled vector icons (silent / airplane / recovery /
  bootloader + masks), copy into the APK as is.

## Resources (resources.arsc)
* strings (default locale): `silent` = «Без звука», `airplane` = «Полёт»,
  `recovery` = «Режим\nвосстановления», `bootloader` = «Fastboot»,
  `slider_view_content_left_description` = «Вверх Fastboot, вниз режим восстановления».
  User rule: these labels are never shortened.
* dimen `slider_margin_end` = 40dp.

## Porting to a new plugin version
1. baksmali the new stock; put in the two new classes; replace `doReboot` and
   `createTextElement` (compare with the new stock first — if Xiaomi changed them,
   merge by hand); add the receiver registration to `PluginApplication.onCreate`.
2. smali → swap only the changed dex (`../swap_entry.py`, alignment 16384); add the
   drawables and the strings / dimen to resources.arsc.
3. Check: baksmali-diff old vs new — only these methods/classes may differ.

## Island higher (16.12) — `build_island_offset.py`
* Input: our plugin `5b20ba41` (power menu on the author's update). Output `661f510b`.
* Only `classes2.dex` changes, one method:
  `miui/systemui/dynamicisland/data/repository/DynamicIslandSizeRepository.updateCutoutY(F)V`
  (`smali/DynamicIslandSizeRepository.updateCutoutY.smali`). SystemUI hands the plugin the
  front-camera centre (cutoutY); the island and its touch area are centred on it. The patch
  subtracts `Settings.System hos_island_offset` dp (unset = 4, 0 = stock) when cutoutY > 0.
* Recovery zip: `make_plugin_zip.py <apk> <zip> "plugin: island higher + power menu"`
  (accepts 5b20ba41 / 442d79f2 / stock 911dd461).
* Tuning on the phone: module `hos_island_tune` (Action = 0→2→4→6→8 dp + SystemUI restart),
  or `settings put system hos_island_offset <dp>` and restart SystemUI.
