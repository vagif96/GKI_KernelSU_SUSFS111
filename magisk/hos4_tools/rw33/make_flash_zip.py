#!/usr/bin/env python3
"""FLASH_RW33.zip = FLASH_RW33.cmd (CRLF) + README_FLASH.txt (UTF-8 BOM, CRLF)
+ init_boot_ksu_clean.img + hos4_v30_fix_links_RECOVERY.zip (md5-checked).
usage: make_flash_zip.py <init_boot_ksu_clean.img> <hos4_v30_fix_links_RECOVERY.zip> <out.zip>"""
import hashlib, os, sys, zipfile
here = os.path.dirname(os.path.abspath(__file__))
ib, lz, out = sys.argv[1:4]
want = {ib: '14c869b26fe65840f704913d8c99487d', lz: '1b3400ffd4c7f79b14df51414c6fd7cb'}
def crlf(b): return b.replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('FLASH_RW33.cmd', crlf(open(os.path.join(here, 'FLASH_RW33.cmd'), 'rb').read()))
    z.writestr('README_FLASH.txt', b'\xef\xbb\xbf' + crlf(open(os.path.join(here, 'README_FLASH.txt'), 'rb').read()))
    for p, m in want.items():
        d = open(p, 'rb').read()
        assert hashlib.md5(d).hexdigest() == m, p
        z.writestr(os.path.basename(p), d)
print(out, os.path.getsize(out))
