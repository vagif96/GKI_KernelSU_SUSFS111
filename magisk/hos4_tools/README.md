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
| `swap_entry.py` | replaces one entry of an APK keeping 16 KB alignment of the rest |

PowerKeeper / MISettings: `../ryu_hz/build.py`. Settings icons + Wi-Fi: `../hyperos_settings_icons`.
Status, md5s and decisions: `../TRACKER_17PROMAX.md`.
