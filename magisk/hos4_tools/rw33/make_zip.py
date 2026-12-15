#!/usr/bin/env python3
"""hos33_rw_files.zip = apply.ps1 + README + mod files in the Kitchen layout.
usage: make_zip.py <1_files_for_repack of the 3.0 backup> <3.3 modded build.prop> <out.zip>"""
import os, sys, zipfile, hashlib
here = os.path.dirname(os.path.abspath(__file__))
rep, bprop, out = sys.argv[1:4]
want = {
 'system_ext/priv-app/Settings/Settings.apk': '7bd0237c34c5375ef8b390465d09f662',
 'system_ext/app/PowerKeeper/PowerKeeper.apk': '95e85998a4cd2c4bfa05e7bae6781854',
 'product/priv-app/MISettings/MISettings.apk': '107448df7ffadd9e6b9e1cab84882c12',
 'product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk': '442d79f2c8327526fa9b3997c2f60ffb',
 'product/etc/device_features/popsicle.xml': '535d757b38a5a3760f0d117f9efc94e7',
 'product/etc/build.prop': '3d6458b9e7da5eec067446fcdfdd82ba',
 'odm/etc/audio_policy_engine_stream_volumes_mi.xml': 'f8ef355ae45dd74e3904a90ffb3d18b2',
 'odm/etc/camera/popsicle/bokehsettings.json': '81b4eb8586912013be1e05b6fd95bb14',
}
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for n in ('apply.ps1', 'README.txt'):
        data = open(os.path.join(here, n), 'rb').read()
        if n.endswith('.ps1') or n.endswith('.txt'):
            data = data.replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')
            if n == 'README.txt': data = b'\xef\xbb\xbf' + data
        z.writestr(n, data)
    for rel, md5 in want.items():
        p = bprop if rel.endswith('build.prop') else os.path.join(rep, rel)
        data = open(p, 'rb').read()
        assert hashlib.md5(data).hexdigest() == md5, rel
        z.writestr(rel, data)
print(out, os.path.getsize(out))
