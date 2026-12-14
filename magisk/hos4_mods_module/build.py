#!/usr/bin/env python3
"""Pack module/ + mod files into hos4_mods_KSU.zip.
usage: build.py <dir with the repack layout: system_ext/..., product/..., odm/...> [out.zip]
(the layout of 1_files_for_repack in the mods backup)"""
import os, sys, zipfile, hashlib
here = os.path.dirname(os.path.abspath(__file__))
src_files = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, 'hos4_mods_KSU.zip')
mod = os.path.join(here, 'module')
entries = {n: open(os.path.join(mod, n), 'rb').read() for n in sorted(os.listdir(mod))}
for line in entries['list.txt'].decode().splitlines():
    if line.startswith('#') or '|' not in line: continue
    name, tgt, smd5, ssize, mmd5, file, hide = line.split('|')
    data = open(os.path.join(src_files, tgt.lstrip('/')), 'rb').read()
    assert hashlib.md5(data).hexdigest() == mmd5, (name, 'md5 mismatch')
    entries[file] = data
with zipfile.ZipFile(out, 'w') as z:
    for name in sorted(entries):
        zi = zipfile.ZipInfo(name, date_time=(2026, 12, 15, 0, 0, 0))
        zi.external_attr = ((0o100755 if name.endswith('.sh') else 0o100644) << 16)
        zi.compress_type = zipfile.ZIP_DEFLATED
        z.writestr(zi, entries[name])
print(out, os.path.getsize(out))
