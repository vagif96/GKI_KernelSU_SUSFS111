#!/usr/bin/env python3
"""Pack module/ into hos_boost_charge_KSU.zip (root manager module, scripts 0755)."""
import os, sys, zipfile
here = os.path.dirname(os.path.abspath(__file__))
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, 'hos_boost_charge_KSU.zip')
src = os.path.join(here, 'module')
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for name in sorted(os.listdir(src)):
        zi = zipfile.ZipInfo(name, date_time=(2026, 12, 15, 0, 0, 0))
        zi.external_attr = ((0o100755 if name.endswith('.sh') else 0o100644) << 16)
        zi.compress_type = zipfile.ZIP_DEFLATED
        z.writestr(zi, open(os.path.join(src, name), 'rb').read())
print(out)
