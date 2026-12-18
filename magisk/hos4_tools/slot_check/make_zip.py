#!/usr/bin/env python3
"""Pack hos_slot_check_KSU.zip (read-only A/B slot report at install time, then aborts).
usage: make_zip.py [out.zip]"""
import hashlib, os, sys, zipfile
here = os.path.dirname(os.path.abspath(__file__))
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, 'hos_slot_check_KSU.zip')
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for name in ('customize.sh', 'module.prop'):
        zi = zipfile.ZipInfo(name, date_time=(2026, 12, 18, 0, 0, 0))
        zi.external_attr = ((0o100755 if name.endswith('.sh') else 0o100644) << 16)
        zi.compress_type = zipfile.ZIP_DEFLATED
        z.writestr(zi, open(os.path.join(here, name), 'rb').read())
print(out, hashlib.md5(open(out, 'rb').read()).hexdigest())
