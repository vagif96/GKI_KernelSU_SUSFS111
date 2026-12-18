#!/usr/bin/env python3
"""Pack module/ + plugin v3 into hos_island_KSU.zip (one file: plugin + height tuning).
usage: build.py <MIUISystemUIPlugin_d2aef3bd.apk> <MIUISystemUIPlugin_5b20ba41.apk> [out.zip]
       (5b20ba41 = our power-menu plugin, bundled as the rollback copy)
       build.py --diag [out.zip]   -> hos_island_diag_KSU.zip (report at install time, then aborts)
The apk is built by hos4_tools/plugin_patches/build_island_offset.py (not kept in git)."""
import hashlib, os, sys, zipfile
here = os.path.dirname(os.path.abspath(__file__))
if sys.argv[1] == '--diag':
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, 'hos_island_diag_KSU.zip')
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        for name in sorted(os.listdir(os.path.join(here, 'diag'))):
            zi = zipfile.ZipInfo(name, date_time=(2026, 12, 16, 0, 0, 0))
            zi.external_attr = ((0o100755 if name.endswith('.sh') else 0o100644) << 16)
            zi.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(zi, open(os.path.join(here, 'diag', name), 'rb').read())
    print(out, hashlib.md5(open(out, 'rb').read()).hexdigest())
    sys.exit(0)
apk, orig = sys.argv[1:3]
out = sys.argv[3] if len(sys.argv) > 3 else os.path.join(here, 'hos_island_KSU.zip')
data = open(apk, 'rb').read()
assert hashlib.md5(data).hexdigest() == 'd2aef3bd091fa501b6c13f1f07ec00af', 'not plugin v3 d2aef3bd'
odata = open(orig, 'rb').read()
assert hashlib.md5(odata).hexdigest() == '5b20ba4144f2f67b8a78f60b8f8375e7', 'not plugin 5b20ba41'
src = os.path.join(here, 'module')
def add(z, name, blob):
    zi = zipfile.ZipInfo(name, date_time=(2026, 12, 16, 0, 0, 0))
    zi.external_attr = ((0o100755 if name.endswith('.sh') else 0o100644) << 16)
    zi.compress_type = zipfile.ZIP_DEFLATED
    z.writestr(zi, blob)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for root, dirs, files in sorted(os.walk(src)):
        dirs.sort()
        for f in sorted(files):
            path = os.path.join(root, f)
            add(z, os.path.relpath(path, src).replace(os.sep, '/'), open(path, 'rb').read())
    add(z, 'MIUISystemUIPlugin.apk', data)
    add(z, 'orig_5b20ba41.apk', odata)
print(out, hashlib.md5(open(out, 'rb').read()).hexdigest())
