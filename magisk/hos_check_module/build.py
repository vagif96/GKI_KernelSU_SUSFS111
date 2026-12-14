#!/usr/bin/env python3
"""Pack module/ + ../hos4_tools/hos_check.sh into hos_check_KSU.zip (root manager module)."""
import os, sys, zipfile
here = os.path.dirname(os.path.abspath(__file__))
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, 'hos_check_KSU.zip')
src = os.path.join(here, 'module')
files = {n: open(os.path.join(src, n), 'rb').read() for n in sorted(os.listdir(src))}
files['hos_check.sh'] = open(os.path.join(here, '..', 'hos4_tools', 'hos_check.sh'), 'rb').read()
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for name in sorted(files):
        zi = zipfile.ZipInfo(name, date_time=(2026, 12, 14, 0, 0, 0))
        zi.external_attr = ((0o100755 if name.endswith('.sh') else 0o100644) << 16)
        zi.compress_type = zipfile.ZIP_DEFLATED
        z.writestr(zi, files[name])
print(out)
