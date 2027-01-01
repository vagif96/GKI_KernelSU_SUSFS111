# [4.0] Port of the mods to firmware 3.6.1 (popsicle)

Run in order, each from the unpacked MIO-KITCHEN project folder (`product`, `system_ext`, `odm`, `config`):

1. `check361.cmd` — read-only report (`check361.txt`).
2. `apply361.cmd` — needs `mods361\` (the nine modded files, not stored here); checks md5, copies, removes the debloat list.
3. `build361.cmd` — `product`/`system_ext` as ext4 RW, `odm` as EROFS lz4hc 9 (same arguments as MIO-KITCHEN), `super_new.img`. Flashes nothing.

For a new firmware the md5 lists in the three scripts must be updated.
Settings.apk: re-apply `../settings_patches/smali` to the new `classes3.dex`, then `../transplant_settings.py`
and `../../hos_settings_lib/wifi_title.py` (only if the new resources are unchanged; otherwise use
`../../hyperos_settings_icons/patcher`).

Before flashing: drag the full firmware's `images` folder onto `check_boot361.cmd` (phone on USB, root for shell).
It compares the boot images with both slots of the phone and the untouched super partitions with 3.6.1; read-only.
