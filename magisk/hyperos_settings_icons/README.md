# HyperOS Settings Icons

KernelSU / KSU Next / Magisk module: HyperOS-style icons (coloured squircle + white
glyph) in **Settings → Additional settings** (`xml/other_personal_settings`).

It is **not built for one firmware**: the Settings.apk of the phone is patched on
the phone, at install time, by a small static arm64 program (`bin/hos_patch`, Go
source in `patcher/`).  Tested against the Xiaomi 17 Pro Max Settings.apk
(9380569b): resources.arsc, both Wi-Fi screens and the 39 icon drawables come out
byte-identical to our Settings mod 7bd0237c.  Meant for other HyperOS 3 phones too.

## What the patcher changes

* `resources.arsc`: new drawable entries appended (existing resource ids and values
  untouched; plain, offset16 and sparse type chunks, UTF-8 / UTF-16 pools);
* the screen XML: `android:icon` + `miuisettings:showIcon="true"` on every entry
  (entries that already have a hidden icon only get `showIcon`);
* the drawables are added; every other zip entry (dex included) is copied
  byte-for-byte; the original APK signing block is kept.

Entries without their own icon in `icons/map.txt` get a grey gear icon; the
installer lists them.  The output is checked before it is used (original entries
unchanged, new drawables resolve, icons reference them); on any error nothing is
changed.

## Wi-Fi: saved networks

Wi-Fi → Advanced → Saved networks opens the stock Android screen
(`Settings$SavedAccessPointsSettingsActivity`: details, QR sharing, forget/connect
for every saved network), as our Settings mod does
(`patcher/wifi.go`).  The three Compose items of the network details page are put
into hidden categories (a ComposeView crashes inside the miuix activity).  If the
firmware lacks the activity or the screens differ, this part is skipped and only
the icons are added.  To keep MIUI's screen: `touch /data/adb/hyperos_icons_no_wifi`
and reinstall the module.

## Optional: per-app refresh rate in the adaptive mode

`python3 build.py --powerkeeper PowerKeeper.apk --misettings MiSettings.apk` adds two
prebuilt parts made by `../hos_hz` from the target phone's APKs (`parts/powerkeeper`,
`parts/misettings`): Xiaomi's "Apps using high refresh rate" screen is shown also in
the "Default (recommended)" mode, and apps switched off there run at 60 Hz.
`service.sh` sets PowerKeeper's misc `custom_switch` = `{"fucSwitch":"true"}` (enables the
screen on models PowerKeeper does not list).  These parts are used only if the phone has
exactly the APKs they were built from and switch off after a firmware update.

## Display: AI image processing

At every boot `post-fs-data.sh` copies `/product/etc/device_features/<ro.product.device>.xml`,
sets `support_screen_enhance_engine`, `support_AI_display` and
`support_SR_for_image_display` to true (adds missing ones) and bind-mounts the copy:
Settings > Display shows "AI image processing".  Works on the current file, so firmware
updates need nothing.  Whether each feature does something depends on the hardware
(POCO F5: vppservice + video_box v2, no MEMC driver).  The "Super resolution" (video)
and MEMC entries only need `debug.config.media.video.ais.support` /
`debug.config.media.video.frc.support` = true, which the script sets at every boot
(`/data/adb/hyperos_icons_no_memc` leaves MEMC out).  SR for images is switched off in
Settings' code itself (`isSrForImageSupport()` always returns false).  `touch /data/adb/hyperos_icons_no_ai`
turns this part off.

## On the phone

* install: `customize.sh` patches `pm path com.android.settings` into
  `/data/adb/modules/hyperos_settings_icons/Settings.apk`;
* boot: `post-fs-data.sh` bind-mounts it over the original (log: `boot.log`) from a
  hard link in `/data/misc/hyperos_settings_icons/`: Zygisk implementations
  (ReZygisk) remove mounts whose source is in `/data/adb/modules` from app
  processes, Settings included;
  after a firmware update the new Settings.apk is patched again automatically;
* `service.sh` compiles Settings once (speed-profile) 3 minutes after boot.

Refuses to install next to the older tweak / icon modules (they patch
the same file).  Remove the module and reboot to undo.  If something goes wrong
during boot, KernelSU safe mode (volume down several times) disables modules.

## Build

```sh
python3 build.py        # needs go, java, node/npm; -> out/hyperos_settings_icons-v1.0.zip
```

Icons per key: `../hos_settings_lib/icons.py` + `EXTRA` in `build.py`; download/vector helpers:
`../hos_settings_lib/icon_tools.py`.  Needs the apktool framework (`apktool if framework-res.apk`
from the phone).  The patcher alone, for a PC test run: `cd patcher && go build -o hos_patch main.go wifi.go`,
then `./hos_patch Settings.apk out.apk <icons dir>`.
