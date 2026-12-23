#!/usr/bin/env python3
"""Move our Settings mod from a built APK (donor, e.g. the current Settings mod) onto a new
port's Settings.apk (base) whose content is otherwise unchanged.

  transplant_settings.py --base Settings_new.apk --donor Settings_mod.apk \
        --classes3 classes3_new.dex --out Settings_out.apk

Taken from the donor: resources.arsc, the 3 patched XML screens and the added icon
drawables (res/drawable/hos_icon_*.xml); classes3.dex comes from --classes3 (the base's
classes3 re-patched with smali). Nothing is renamed: the donor already uses the hos_ names
(hos_icon_* drawables, hos_hidden_* Wi-Fi keys).
Everything else is copied from the base byte for byte (apk_patch.rebuild_zip keeps
alignment: .so 16 KB, other stored entries 4 B; the base's signing block is kept).
"""
import argparse, os, sys, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'hos_settings_lib'))
import apk_patch  # noqa: E402

XMLS = ['res/xml/other_personal_settings.xml', 'res/xml/wifi_configure_settings.xml',
        'res/xml/wifi_network_details_fragment2.xml']
ICON_PREFIX = 'res/drawable/hos_icon_'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--base', required=True)
    ap.add_argument('--donor', required=True)
    ap.add_argument('--classes3', required=True)
    ap.add_argument('--out', required=True)
    a = ap.parse_args()
    base, donor = zipfile.ZipFile(a.base), zipfile.ZipFile(a.donor)
    bnames = set(base.namelist())
    replace = {'classes3.dex': open(a.classes3, 'rb').read(),
               'resources.arsc': donor.read('resources.arsc')}
    for x in XMLS:
        replace[x] = donor.read(x)
    add = []
    for name in donor.namelist():
        if name not in bnames:
            assert name.startswith(ICON_PREFIX) and name.endswith('.xml'), name
            add.append((name, donor.read(name)))
    if not add:
        sys.exit('donor has no hos_icon_ drawables: is it our Settings mod?')
    print('added drawables:', len(add))
    out = apk_patch.rebuild_zip(open(a.base, 'rb').read(), replace=replace, add=add)
    with open(a.out, 'wb') as f:
        f.write(out)
    print('wrote', a.out)


if __name__ == '__main__':
    main()
