#!/usr/bin/env python3
"""From the port author's UPDATE_DIRTY.bat (keep data) make UPDATE_DIRTY_RW.bat:

* super: images\\super_new.img (our RW image) instead of images\\super_sparse.img
  (the author's original stays untouched = rollback with his own scripts);
* boot / init_boot: images\\boot_ksu.img / images\\init_boot_ksu.img when present
  (keeps KernelSU — only if the kernel did not change), otherwise the author's;
* recovery_a/_b are NOT flashed: the custom recovery is needed right after this script
  to flash the symlink-fix zip and wipe Dalvik/ART cache before the first boot;
* vbmeta as is (never --disable-verity/--disable-verification on this bootloader);
* checks the product name, lists super images + confirmation, stops without reboot
  if vbmeta or super fails, and reboots to RECOVERY at the end.

usage: make_update_rw.py <author UPDATE_DIRTY.bat> <out dir>
"""
import os, re, sys

src, outdir = sys.argv[1], sys.argv[2]
L = open(src, 'rb').read().decode('ascii').replace('\r\n', '\n').split('\n')
i1 = next(i for i, l in enumerate(L) if l.startswith('echo [1/2]'))
i2 = next(i for i, l in enumerate(L) if l.startswith('echo [2/2]'))
fw, skipped = [], []
for l in L[i1 + 1:i2]:
    if not l.strip() or l.strip() == 'echo.':
        continue
    if re.match(r'^%fastboot% flash recovery_[ab] ', l):
        skipped.append(l)
        continue
    l = re.sub(r'^(%fastboot% flash boot_[ab]) images\\boot\.img$', r'\1 %boot%', l)
    l = re.sub(r'^(%fastboot% flash init_boot_[ab]) images\\init_boot\.img$', r'\1 %initboot%', l)
    if re.match(r'^%fastboot% flash vbmeta_[ab] images\\vbmeta\.img$', l):
        l += ' || goto flash_err'
    assert '--disable-verity' not in l
    fw.append(l)
fwtxt = '\n'.join(fw)
assert fwtxt.count('%boot%') == 2 and fwtxt.count('%initboot%') == 2, 'boot / init_boot lines not found'
print('skipped (custom recovery kept):', skipped)

bat = r'''@echo off
cd /d "%~dp0"

set device=invalid
set device1=popsicle
set device2=missi
set fastboot=META-INF\fastboot.exe
set super=
set boot=images\boot.img
set initboot=images\init_boot.img
set ksu=0

title UPDATE DIRTY RW (keep data, RW super, custom recovery kept)
color 0a

echo.
echo ===================================================================
echo     UPDATE DIRTY RW: kernel/modem + vbmeta + RW SUPER, KEEPS DATA
echo     Does not touch ABL/XBL and the custom recovery.
echo     Reboots to RECOVERY at the end: flash the links-fix zip there.
echo ===================================================================
echo.

if not exist "%fastboot%" (
    echo [ERROR] %fastboot% not found!
    goto fail
)
if not exist "images\super_new.img" (
    echo [ERROR] images\super_new.img not found - put the RW super there
    goto fail
)
set super=images\super_new.img
echo Super images found in images\:
for %%F in ("images\super*.img") do echo     %%~nxF    %%~zF bytes    %%~tF
echo.
for %%F in ("%super%") do echo [OK] RW super to flash:  %%~nxF    %%~zF bytes    %%~tF
echo.
set conf=n
set /p conf="Flash this RW super and KEEP DATA? (y/n): "
if /i not "%conf%"=="y" (
    echo Cancelled. Nothing was flashed.
    goto fail
)

if exist "images\boot_ksu.img" set boot=images\boot_ksu.img
if exist "images\boot_ksu.img" set ksu=1
if exist "images\init_boot_ksu.img" set initboot=images\init_boot_ksu.img
if exist "images\init_boot_ksu.img" set ksu=1
echo [OK] boot:      %boot%
echo [OK] init_boot: %initboot%
if "%ksu%"=="0" echo [INFO] No boot_ksu.img / init_boot_ksu.img - author's kernel, no root until KernelSU is set up again.
echo.

echo Waiting for device in FASTBOOT mode...
:wait_device
for /f "tokens=2" %%D in ('%fastboot% getvar product 2^>^&1 ^| findstr /l /b /c:"product:"') do set device=%%D
if "%device%"=="invalid" (
    timeout /t 3 /nobreak >nul
    goto wait_device
)
echo [OK] Device detected: %device%
if /i "%device%"=="%device1%" goto device_ok
if /i "%device%"=="%device2%" goto device_ok
echo [STOP] Unexpected device "%device%" - expected popsicle. Nothing was flashed.
goto fail
:device_ok

echo.
echo [1/2] Flashing kernel, vbmeta and modem/DSP (ABL/XBL and recovery untouched)...
''' + fwtxt + r'''

echo.
echo [2/2] Flashing RW SUPER partition - about 5-10 minutes, do NOT disconnect USB!
%fastboot% snapshot-update cancel
%fastboot% flash super "%super%" || goto flash_err
%fastboot% set_active a

echo.
echo ===================================================================
echo     DONE. The phone reboots to RECOVERY now. There:
echo       1. Install hos4_v28_fix_links_RECOVERY.zip
echo       2. Wipe - Dalvik / ART Cache
echo       3. Reboot - System. First boot can take 5-10 minutes.
if "%ksu%"=="0" echo     Author's kernel was flashed: set up KernelSU again afterwards.
echo ===================================================================
echo.
%fastboot% reboot recovery
pause
exit /b 0

:flash_err
echo.
echo [ERROR] A fastboot command failed. The phone was NOT rebooted.
echo         Do not reboot it - send a screenshot of this window.
:fail
echo.
pause
exit /b 1
'''
assert all(ord(c) < 128 for c in bat)
depth = 0
for ln in bat.split('\n'):              # cmd: no parentheses in echo inside ( ) blocks
    s = ln.strip()
    if depth > 0 and s.lower().startswith('echo') and ('(' in s or ')' in s):
        raise SystemExit('paren in block echo: ' + s)
    if s.endswith('('):
        depth += 1
    if s == ')':
        depth -= 1
assert depth == 0
with open(os.path.join(outdir, 'UPDATE_DIRTY_RW.bat'), 'wb') as f:
    f.write(bat.replace('\n', '\r\n').encode('ascii'))
print('wrote UPDATE_DIRTY_RW.bat')
