#!/usr/bin/env python3
"""From the port author's INSTALL_CLEAN.bat make two installers (put them next to it):

  INSTALL_CLEAN_RW.bat        flashes the RW super: images\\super_new.img, or images\\super_sparse.img
                              when the original was renamed to *old*, or E:\\super_new.img
  INSTALL_CLEAN_ORIGINAL.bat  rollback: flashes the original super (images\\*old*.img)

Both: the author's firmware list as is (vbmeta WITHOUT --disable-verity/--disable-verification:
with the flags this bootloader loops into fastboot), optional images\\boot_ksu.img /
images\\init_boot_ksu.img instead of the stock kernel (keeps KernelSU), format prompt
(1 = format, 0 = keep data), a list of super images with dates + confirmation,
and a stop without reboot if vbmeta or super fails.

usage: make_install_rw.py <author INSTALL_CLEAN.bat> <out dir> [--reboot-recovery]
  --reboot-recovery: the RW installer ends in recovery (flash the symlink-fix zip there,
                     before the first boot of the new image) instead of rebooting to system
"""
import os, re, sys

src, outdir = sys.argv[1], sys.argv[2]
to_recovery = '--reboot-recovery' in sys.argv[3:]
L = open(src, 'rb').read().decode('ascii').replace('\r\n', '\n').split('\n')
i3 = next(i for i, l in enumerate(L) if l.startswith('echo [3/4]'))
i4 = next(i for i, l in enumerate(L) if l.startswith('echo [4/4]'))
fw = L[i3 + 1:i4]
while fw and fw[0].strip() in ('echo.', ''):
    fw.pop(0)
while fw and fw[-1].strip() in ('echo.', ''):
    fw.pop()
out = []
for l in fw:
    l = re.sub(r'^(%fastboot% flash boot_[ab]) images\\boot\.img$', r'\1 %boot%', l)
    l = re.sub(r'^(%fastboot% flash init_boot_[ab]) images\\init_boot\.img$', r'\1 %initboot%', l)
    if re.match(r'^%fastboot% flash vbmeta_[ab] images\\vbmeta\.img$', l):
        l += ' || goto flash_err'
    assert '--disable-verity' not in l
    out.append(l)
fwtxt = '\n'.join(out)
assert fwtxt.count('%boot%') == 2 and fwtxt.count('%initboot%') == 2, 'boot / init_boot lines not found'

TOP = r'''@echo off
cd /d "%~dp0"

set device=invalid
set device1=popsicle
set device2=missi
set fastboot=META-INF\fastboot.exe
set super=
set orig=
set boot=images\boot.img
set initboot=images\init_boot.img
set ksu=0
'''
LIST = r'''
for %%F in ("images\*old*.img") do set orig=images\%%~nxF
echo Super images found in images\:
for %%F in ("images\super*.img") do echo     %%~nxF    %%~zF bytes    %%~tF
echo.
'''
KSU = r'''
if exist "images\boot_ksu.img" set boot=images\boot_ksu.img
if exist "images\boot_ksu.img" set ksu=1
if exist "images\init_boot_ksu.img" set initboot=images\init_boot_ksu.img
if exist "images\init_boot_ksu.img" set ksu=1
echo [OK] boot:      %boot%
echo [OK] init_boot: %initboot%
if "%ksu%"=="0" echo [INFO] No boot_ksu.img / init_boot_ksu.img - stock kernel, NO root after install.
echo.
'''
WAIT = r'''
echo [1/4] Waiting for device in FASTBOOT mode...
echo.
:wait_device
for /f "tokens=2" %%D in ('%fastboot% getvar product 2^>^&1 ^| findstr /l /b /c:"product:"') do set device=%%D
if "%device%"=="invalid" (
    timeout /t 3 /nobreak >nul
    goto wait_device
)
echo [OK] Device detected: %device%
echo.
if /i "%device%"=="%device1%" goto device_ok
if /i "%device%"=="%device2%" goto device_ok
echo [WARNING] Reported product name is: %device%
echo           Expected target device: %device1% or %device2%
set ignore_check=n
set /p ignore_check="Do you want to continue anyway? (y/n): "
if /i not "%ignore_check%"=="y" (
    echo Installation cancelled by user.
    goto fail
)
:device_ok
echo.
echo [2/4] Data Wipe Option (Format Data):
set data=1
set /p data="Press 1 for FORMAT DATA (Clean Install) or 0 to KEEP DATA: "
if /i "%data%"=="1" (
    echo.
    echo [FORMAT] Wiping userdata, metadata and frp partitions...
    %fastboot% erase userdata
    %fastboot% erase metadata
    %fastboot% erase frp
    echo [FORMAT] Done!
)
echo.
echo [3/4] Flashing firmware and kernel...
echo.
'''
TAIL = r'''
echo.
echo ===================================================================
echo     INSTALLATION COMPLETED. The phone reboots now.
echo     First boot can take 5-10 minutes.
if "%ksu%"=="0" echo     Stock kernel was flashed: install your KernelSU boot afterwards.
echo ===================================================================
echo.
%fastboot% reboot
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

def superflash(label):
    return f'''
echo.
echo [4/4] Flashing {label} SUPER partition...
echo       This will take 5-10 minutes. Do NOT disconnect the USB cable!
echo.
%fastboot% snapshot-update cancel
%fastboot% flash super "%super%" || goto flash_err
%fastboot% set_active a
'''

TAIL_REC = TAIL.replace('%fastboot% reboot\n', '%fastboot% reboot recovery\n').replace(
    'echo     INSTALLATION COMPLETED. The phone reboots now.',
    'echo     INSTALLATION COMPLETED. The phone reboots to RECOVERY now:\necho     flash the links-fix zip there, then Reboot - System.')
rw = TOP + '\ntitle INSTALL CLEAN RW (RW super)\ncolor 0b\n\nif not exist "%fastboot%" (\n    echo [ERROR] %fastboot% not found!\n    goto fail\n)\n' + LIST + r'''if exist "images\super_new.img" set super=images\super_new.img
if not defined super if defined orig if exist "images\super_sparse.img" set super=images\super_sparse.img
if not defined super if exist "E:\super_new.img" set super=E:\super_new.img
if not defined super (
    echo [ERROR] RW super not found: need images\super_new.img
    goto fail
)
for %%F in ("%super%") do echo [OK] RW super to flash:  %%~nxF    %%~zF bytes    %%~tF
if defined orig echo [OK] Original kept as:   %orig%
echo.
set conf=n
set /p conf="Is the RW super above the NEW file? (y/n): "
if /i not "%conf%"=="y" (
    echo Cancelled. Nothing was flashed.
    goto fail
)
''' + KSU + WAIT + fwtxt + superflash('RW') + (TAIL_REC if to_recovery else TAIL)

orig = TOP + '\ntitle INSTALL CLEAN ORIGINAL (rollback)\ncolor 0e\n\nif not exist "%fastboot%" (\n    echo [ERROR] %fastboot% not found!\n    goto fail\n)\n' + LIST + r'''if not defined orig (
    echo [ERROR] Original super not found: need images\*old*.img
    goto fail
)
set super=%orig%
for %%F in ("%super%") do echo [OK] ORIGINAL super to flash:  %%~nxF    %%~zF bytes    %%~tF
echo.
set conf=n
set /p conf="Is this the ORIGINAL super - the OLD date? (y/n): "
if /i not "%conf%"=="y" (
    echo Cancelled. Nothing was flashed.
    goto fail
)
''' + KSU + WAIT + fwtxt + superflash('ORIGINAL') + TAIL

for name, txt in (('INSTALL_CLEAN_RW.bat', rw), ('INSTALL_CLEAN_ORIGINAL.bat', orig)):
    assert all(ord(c) < 128 for c in txt)
    depth = 0
    for ln in txt.split('\n'):            # cmd: no parentheses in echo inside ( ) blocks
        s = ln.strip()
        if depth > 0 and s.lower().startswith('echo') and ('(' in s or ')' in s):
            raise SystemExit(f'paren in block echo: {name}: {s}')
        if s.endswith('('):
            depth += 1
        if s == ')':
            depth -= 1
    assert depth == 0, name
    with open(os.path.join(outdir, name), 'wb') as f:
        f.write(txt.replace('\n', '\r\n').encode('ascii'))
    print('wrote', name)
