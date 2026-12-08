#!/usr/bin/env python3
"""Move our Settings mod from a built APK (donor, e.g. Settings v8) onto a new port's
Settings.apk (base) whose content is otherwise unchanged.

  transplant_settings.py --base Settings_new.apk --donor Settings_v8.apk \
        --classes3 classes3_new.dex --out Settings_out.apk

Taken from the donor: resources.arsc, the 3 patched XML screens and the added icon
drawables; classes3.dex comes from --classes3 (the base's classes3 re-patched with smali).
Old internal names are renamed in place, same length, so no offsets change:
  ryu_icon_  -> hos_icon_   (resource keys + drawable file names)
  ryu_hidden_-> hos_hidden_ (preference keys of the hidden Wi-Fi Compose items)
Everything else is copied from the base byte for byte (apk_patch.rebuild_zip keeps
alignment: .so 16 KB, other stored entries 4 B; the base's signing block is kept).
"""
import argparse, os, sys, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'ryu_settings_icons'))
import apk_patch  # noqa: E402

XMLS = ['res/xml/other_personal_settings.xml', 'res/xml/wifi_configure_settings.xml',
        'res/xml/wifi_network_details_fragment2.xml']
RENAMES = [('ryu_icon_', 'hos_icon_'), ('ryu_hidden_', 'hos_hidden_')]


def rename(data):
    n = 0
    for old, new in RENAMES:
        for enc in ('utf-8', 'utf-16-le'):
            o, w = old.encode(enc), new.encode(enc)
            assert len(o) == len(w)
            n += data.count(o)
            data = data.replace(o, w)
    for enc in ('utf-8', 'utf-16-le'):
        assert 'ryu_'.encode(enc) not in data, 'old prefix left'
    return data, n


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--base', required=True)
    ap.add_argument('--donor', required=True)
    ap.add_argument('--classes3', required=True)
    ap.add_argument('--out', required=True)
    a = ap.parse_args()
    base, donor = zipfile.ZipFile(a.base), zipfile.ZipFile(a.donor)
    bnames = set(base.namelist())
    replace = {'classes3.dex': open(a.classes3, 'rb').read()}
    arsc, n = rename(donor.read('resources.arsc'))
    print('resources.arsc renamed strings:', n)
    replace['resources.arsc'] = arsc
    for x in XMLS:
        d, n = rename(donor.read(x))
        replace[x] = d
        print(x, 'renamed strings:', n)
    add = []
    for name in donor.namelist():
        if name not in bnames:
            assert name.startswith('res/drawable/ryu_icon_') and name.endswith('.xml'), name
            d, _ = rename(donor.read(name))
            add.append((name.replace('ryu_icon_', 'hos_icon_'), d))
    print('added drawables:', len(add))
    out = apk_patch.rebuild_zip(open(a.base, 'rb').read(), replace=replace, add=add)
    with open(a.out, 'wb') as f:
        f.write(out)
    print('wrote', a.out)


if __name__ == '__main__':
    main()
