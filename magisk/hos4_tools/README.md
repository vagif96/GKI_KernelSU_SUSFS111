# hos4_tools — Xiaomi 17 Pro Max (popsicle), port 4.0

Everything needed to redo the 4.0 work on a new port update, kept in git so it survives a
change of the working environment (big built files — APKs, zips, super images — are not kept
here; the user has them, e.g. `hos4_ALL_REPACK.zip`).

| File | What it is |
|---|---|
| `PATCHES.md` | exactly what every modded file changes + image-build pitfalls |
| `report.ps1` | run in the Kitchen project folder after unpacking: md5 of the 8 modded files, debloat targets present, image sizes, folder sizes (in4k) for ext4 sizing, every broken "!<symlink>" file |
| `build_recovery.py` | builds the recovery zips: `all` (symlinks from report + md5-guarded APKs), `logo-install`, `logo-remove` |
| `make_install_rw.py` | from the author's `INSTALL_CLEAN.bat` makes `INSTALL_CLEAN_RW.bat` / `INSTALL_CLEAN_ORIGINAL.bat` (vbmeta without flags, KSU boot, keep/format data) |
| `make_update_rw.py` | from the author's `UPDATE_DIRTY.bat` makes `UPDATE_DIRTY_RW.bat` (keep data, RW super, KSU boot, custom recovery kept, ends in recovery) |
| `bootimg.py` | boot / init_boot / vendor_boot v3/v4 without magiskboot: `info` (kernel release, root marks in kernel/ramdisk, OS patch, AVB footer, vendor modules' vermagic), `swap` (new stock boot + the rooted kernel; `--reproduce` old stock must rebuild the phone's boot byte for byte first) |
| `swap_entry.py` | replaces one entry of an APK keeping 16 KB alignment of the rest |
| `check/`, `pull/`, `dump/`, `cleanup/`, `slot_check/` | one-shot root-manager zips (they abort themselves, nothing stays installed): mod check report, copy SystemUI to Download, partition dump, free space, slot/storage report |
| `author/` | builds `popsicle_mods_v34.zip` for the firmware author (all mod files + diffs + notes) |
| `rw33/` | flash script / package of the 3.3 RW super (template for the next RW flash) |

PowerKeeper / MISettings: `../hos_hz/build.py`. Settings icons + Wi-Fi: `../hyperos_settings_icons`.
Status, md5s and decisions: `../TRACKER_17PROMAX.md`.

## Settings mod on a new port version (done for v2.8)
If the new Settings.apk has the same code/resources as the one v8 was built from (check:
baksmali both, `diff -rq`; androguard resource table compare), move the mod over:
1. classes3: baksmali the new `classes3.dex`, apply `settings_patches/smali/*.patch`
   (`patch -p1` inside the smali tree), copy `DeviceBatteryInfo.smali` to
   `com/android/settings/device/`, smali `--api 28`.
2. `transplant_settings.py --base <new Settings.apk> --donor <our Settings mod> --classes3 <dex> --out …`
   (arsc + 3 xml + 39 hos_icon_ drawables from the donor, nothing renamed; checked: stock 9380569b +
   mod 7bd0237c + its classes3 gives 7bd0237c byte for byte).
`settings_patches/icons/` keeps the 39 compiled icon drawables (framework-only references).
