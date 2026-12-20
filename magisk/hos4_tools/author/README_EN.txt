Mods for the Xiaomi 17 Pro Max (popsicle) port, v3.4 (OS4.0.7.0.XEOEUXM, Android 17)
====================================================================================

The files are laid out by partition (system_ext/, product/, odm/) - copy them over the
same paths in your project. Each mod is built on the stock file of your 3.3 / 3.4 build
(md5 in the table). If a later build ships a DIFFERENT stock file (other md5), do not drop
the old mod in: it has to be rebuilt on the new file (send the new stock file).

* Signing: the APKs keep their original signature block, only the changed zip entries
  differ. APKs on system partitions are not digest-verified at boot, so they work as is.
  Do NOT re-sign them.
* After replacing PowerKeeper and MISettings delete their oat folders (their dex changed):
    system_ext/app/PowerKeeper/oat
    product/priv-app/MISettings/oat
* build.prop: do not replace the file, only add the 2 lines from patches/build.prop.add.txt.
* Text files (xml / json): the exact changes are in patches/*.diff, so they can be redone
  on any version by hand.

file (stock md5 -> mod md5)                         what it does
------------------------------------------------------------------------------------------
system_ext/priv-app/Settings/Settings.apk
  9380569b16594145221a1b31264b0a07 -> 7bd0237c34c5375ef8b390465d09f662
  - "Additional settings": icons for every item; Wi-Fi "Saved networks" opens the full
    stock detail screen
  - Display -> AI image processing: 4th item "AI image enhancement" (isAiSupport forced)
  - About phone -> Details and specs: battery card with the real capacity and wear
    (/sys/class/power_supply/battery/charge_full and charge_full_design, e.g. "7421 mAh (99%)")
  - About phone -> Details and specs: full specs (CPU, battery, camera, screen, resolution,
    RAM). NOTE: these specs titles are hard-coded in Russian.
  - optional: the top picture of About phone is taken from /product/media/about_logo.png
    if that file exists (not included; without it your logo stays)

system_ext/app/PowerKeeper/PowerKeeper.apk  (works together with MISettings)
  b3c8cdeed7525a45fb7991ce847b756d -> 95e85998a4cd2c4bfa05e7bae6781854
product/priv-app/MISettings/MISettings.apk
  6861633d8628a45f492ff35430e84c76 -> 107448df7ffadd9e6b9e1cab84882c12
  - "High refresh rate apps" list always available (also after a format), per-app switch
    applies at once; Xiaomi's default 60 Hz list and cloud video lists no longer force
    apps (YouTube etc.) to 60 Hz. Camera / in-call / phone stay as stock.

system_ext/priv-app/MiuiSystemUI/MiuiSystemUI.apk
  c2be3657a4fd2ab61c9eee65f8626aa0 (3.4) -> 51f811028c6b2757ffec98b30114defc
  - status bar icons about 10 dp higher: dimen status_bar_padding_bottom (0x7f071935)
    0dp -> 20dp in resources.arsc. Code untouched, oat/vdex stay valid.
    Easy to redo on any SystemUI: resources.arsc is STORED, so it is 3 in-place 4-byte
    writes (the value, the CRC-32 in the local header and in the central directory).

product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk
  built on your plugin update b2caad61e1c07a0c7bf7315a62cf2293 (versionCode 183025701;
  system stock 911dd461e675d81d2f7d4f5953585f3e) -> 88d4face45ea022c11268a75749db8b7
  (versionCode 183025702)
  - power menu with 3 sliders: + Recovery and Fastboot (reboot goes through the plugin
    process). NOTE: labels are hard-coded in Russian (silent, airplane, recovery, fastboot).
  - Dynamic Island 4 dp higher: Settings.System hos_island_offset (dp; unset = 4, 0 = stock)
  - the island ignores the OLED anti-burn-in shift: Settings.System hos_island_burn
    (unset or 0 = island stays, 1 = stock shift)
  If you ship a newer plugin (higher versionCode, also as an update in /data), it replaces
  this one and the patch has to be ported.

product/etc/device_features/popsicle.xml
  d3fb79c4947384e07d8d577507f55a91 -> 535d757b38a5a3760f0d117f9efc94e7
  - 3 bools = true: support_screen_enhance_engine, support_AI_display,
    support_SR_for_image_display -> Display -> AI image processing shows
    Super resolution / AI HDR / MEMC   (patches/popsicle.xml.diff)

product/etc/build.prop   (+ 2 lines, patches/build.prop.add.txt)
  debug.config.media.video.ais.support=true
  debug.config.media.video.frc.support=true

odm/etc/audio_policy_engine_stream_volumes_mi.xml
  5828292ff6c33c9976a5fde13e3081da -> f8ef355ae45dd74e3904a90ffb3d18b2
  - EU volume limit removed for wired headphones and Bluetooth

odm/etc/camera/popsicle/bokehsettings.json
  034b458b0a7b3d59aaafc65dbc54023d -> 81b4eb8586912013be1e05b6fd95bb14
  - camera style ORIG: "stylizationTypeMask" 6 -> 14 in bokehCaps.info and
    bokehCaps.info.wide (front 0 untouched)   (patches/bokehsettings.json.diff)

Tested on the phone: everything on 3.3 (same stock files as 3.4). SystemUI: the same patch
was tested on the 3.3 SystemUI; the 3.4 SystemUI file is checked on the PC only.
TECHNICAL_NOTES.md: what exactly was changed inside each APK (smali level).
