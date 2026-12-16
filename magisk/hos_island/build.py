#!/usr/bin/env python3
"""Pack module/ + plugin v2 into hos_island_KSU.zip (one file: plugin + height tuning).
usage: build.py <MIUISystemUIPlugin_73409ee2.apk> [out.zip]
The apk is built by hos4_tools/plugin_patches/build_island_offset.py (not kept in git)."""
import hashlib, os, sys, zipfile
here = os.path.dirname(os.path.abspath(__file__))
apk = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, 'hos_island_KSU.zip')
data = open(apk, 'rb').read()
assert hashlib.md5(data).hexdigest() == '73409ee2746a291c3662ba9313d6095c', 'not plugin v2 73409ee2'
src = os.path.join(here, 'module')
def add(z, name, blob):
    zi = zipfile.ZipInfo(name, date_time=(2026, 12, 16, 0, 0, 0))
    zi.external_attr = ((0o100755 if name.endswith('.sh') else 0o100644) << 16)
    zi.compress_type = zipfile.ZIP_DEFLATED
    z.writestr(zi, blob)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for name in sorted(os.listdir(src)):
        add(z, name, open(os.path.join(src, name), 'rb').read())
    add(z, 'MIUISystemUIPlugin.apk', data)
print(out, hashlib.md5(open(out, 'rb').read()).hexdigest())
