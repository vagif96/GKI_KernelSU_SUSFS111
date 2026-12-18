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

## Island v3 (18.12) — no minute shift, same `build_island_offset.py`
* Output **`d2aef3bd`** (v2 `73409ee2` + one more patch in classes2, nothing else differs).
* Cause of "the island drops by itself": SystemUI `com.miui.systemui.display.OLEDScreenHelper`
  (only when `ro.vendor.display.type` / `ro.display.type` = oled, screen on, no keyguard) runs a
  handler every `mInterval` = 60000 ms: direction 0..3 = left, up, right, down by `mPixels` = 4 px,
  cumulative `setTranslationX/Y` on the nav handle (0x7f0b082c) and the status bar window view
  (0x7f0b0b52, holds the icons), and `DynamicIslandPluginController.updateScreenHelperInfo(dir, true)`
  → plugin bundle `action_avoid_screen_burn_in_tran` → `AvoidScreenBurnInHelper`
  .updateViewForAvoidingScreenBurnIn(view, dir): the island content view moves 4 px
  (`translationStep`, default `CONSTANT_STEP_PX` 4) the same way. Screen off → stop → all
  translations 0, dir -1 → AvoidScreenReset. Seen in the 18.12 report: the action every 60 s.
* The broadcast `systemui.oled.strategy` (extras interval / pixels) that could change the
  step is registered only when `debug.sysui` is true (MiuiDebugConfig.DEBUG) — not usable.
* v3: `updateViewForAvoidingScreenBurnIn` calls a new static
  `hosBurn(View, I)Z` (`smali/AvoidScreenBurnInHelper.hosBurn.smali`) after the reset branch:
  Settings.System `hos_island_burn` = 0 (default) → return (island stays put, logs
  `HosIsland: burn-in shift N ignored`); 1 or any exception → stock shift. The status bar icons
  keep the SystemUI shift (that code is in MiuiSystemUI.apk, not patched).
* Recovery zip: `make_plugin_zip.py <apk> <zip> "plugin: island v3 + power menu"` (now also
  accepts v2 `73409ee2`). Module v6.5 replaces v2 by v3 and keeps the pre-v2 backup.

## Island higher v2 (16.12) — `build_island_offset.py`
* Input: our plugin `5b20ba41` (power menu on the author's update). Output **`73409ee2`**.
* Only `classes2.dex` changes, class
  `miui/systemui/dynamicisland/window/content/DynamicIslandBaseContentView`:
  `calculateBigIslandY()` sets `islandViewMarginTop = max(cutoutY - islandHeight/2, island_mini_y)`
  (non-notch phones; island_mini_y = 3 dp); small / big / expanded island and their animations
  all read that field. The patch calls a new `hosLift(I)I`
  (`smali/DynamicIslandBaseContentView.hosLift.smali`) right before the field is stored:
  minus `Settings.System hos_island_offset` dp (unset = 6, 0 = stock), never below 0,
  logs `HosIsland: top A -> B px, lift N dp`, returns the stock value on any exception.
* v1 (`661f510b`) lowered cutoutY in `DynamicIslandSizeRepository.updateCutoutY` instead.
  That also moved the "shrink into camera" shape, and the lift was barely visible / looked
  like a size change — replaced by v2.
* SystemUI's cutoutY = its dimen `cut_out_center_y` (93.634px in MiuiSystemUI itself);
  stock top margin ≈ 93.6 − 102/2 ≈ 42 px at density 3.
* Recovery zip: `make_plugin_zip.py <apk> <zip> "plugin: island v2 + power menu"`
  (accepts 5b20ba41 / 661f510b / 442d79f2 / stock 911dd461).
* Phone-only (no recovery): module `magisk/hos_island` v2 → `hos_island_KSU.zip` = plugin v2 +
  tuning in one file. A module bind over /product is NOT seen by SystemUI (the root manager /
  SUSFS hides module mounts from apps: SystemUI kept mapping the original inode), so the
  installer writes the apk into /product itself (RW firmware): the product device is mounted a
  second time at /dev/hos_prod, remounted rw there (/product stays ro), new file + rename
  (or in-place `cat` when there is no room for a second copy), old plugin kept as `orig.apk`
  in the module (`orig_5b20ba41.apk` is bundled for the case /product already holds v2).
  **/product/app is a MIUI overlayfs** (`lowerdir=/mnt/vendor/mi_ext/product/app/:/product/app`,
  same for priv-app, framework, ...). The overlay keeps the dentry it looked up at boot, so a
  file renamed into the lower product dir is NOT seen (the overlay still serves the deleted old
  inode, link count 0) until a full kernel reboot; a soft/userspace reboot is not enough. So the
  module (v5) only writes the file and asks for a full reboot; no live SystemUI restart.
  This RW firmware keeps the product superblock read-write (/product is ro per mount), so the
  second mount is `-o rw` and is not remounted ro afterwards. service.sh watchdog after boot:
  2 real SystemUI crashes in 3 min (crash log) → old plugin back + full reboot.
  uninstall.sh puts the old plugin back (seen after a reboot). Action = 0→2→…→12 dp + SystemUI restart.
  Or `settings put system hos_island_offset <dp>` and restart SystemUI.
* Status bar icons (module v6, no SystemUI patch): MiuiSystemUI `status_bar.xml` →
  `status_bar_contents` is a LinearLayout with gravity center_vertical, padding from
  `status_bar_padding_top/bottom` (both 0dp; set again in MiuiPhoneStatusBarView.updatePaddings,
  also used by the keyguard status bar, privacy dot and control-center header). SystemUI's
  resources.arsc has no `<overlayable>`, so a fabricated overlay owned by a /system package
  (SYSTEM_PARTITION policy, idmap2 accepts it for a target without overlayable)
  can set `dimen/status_bar_padding_bottom` = 2N dp → icons rise N dp.
  NOT via `cmd overlay fabricate`: on Android 16 and 17 (checked: android16-release and
  LineageOS lineage-24.0 = API 37, same shell command) it has no `--user` option and it only takes
  integer types — FabricatedOverlay.setResourceValue(name, int dataType, …) enforces
  dataType 16..31, so dimension (0x05) fails "dataType is out of range of [16, 31] (too low)";
  its `--file` XML path goes through the same code ("dimen" is not a known type name).
  Owner must NOT be com.android.shell: OverlayManagerService.onStart wipes shell-owned fabricated
  overlays from its settings at every boot and cleanStaleResourceCache then deletes the .frro.
  Other owners keep settings + enabled state across reboots. Root may use any owner (the owner
  check is skipped for ROOT_UID), so the module uses owner `android` → id `android:hos_sbl`.
  Module v6.3: `hos_island/frro/src/hos/Frro.java` → `module/frro.jar` (dex, `frro/build.sh`),
  run as root `CLASSPATH=frro.jar app_process /system/bin hos.Frro set android hos_sbl
  com.android.systemui com.android.systemui:dimen/status_bar_padding_bottom <2N>`: reflection on
  FabricatedOverlay(name, target) + setOwningPackage(owner) +
  setResourceValue(name, float, COMPLEX_UNIT_DIP, null) (falls back to adding a
  FabricatedOverlayInternalEntry type 5 itself) → OverlayManagerTransaction.Builder
  .registerFabricatedOverlay → IOverlayManager("overlay").commit (root uid passes the owner check).
  Then `cmd overlay enable --user 0 android:hos_sbl` (enable + highest priority).
  Re-registering writes a new .frro path; SystemUI picks up the padding after a restart (menu does
  it). Kept across reboots (/data/resource-cache); uninstall.sh deletes the .frro at post-fs-data
  so the overlay manager drops it. `tune.sh` = backend
  (status / set <island> <icons> / restart / boot), `webroot/index.html` = KSU WebUI menu.
