#!/usr/bin/env python3
"""Pack all mod files for the firmware author into one zip (by partition paths) + README,
md5.txt, patches/ (diffs of the text files, build.prop lines) and TECHNICAL_NOTES.md.

usage: make_author_zip.py <files_dir> <stock_dir> <plugin_v4.apk> <systemui_34_mod.apk> <out.zip>
  files_dir: 1_files_for_repack of the 3.0 backup (Settings, PK, MISettings, popsicle, audio, camera)
  stock_dir: dir with product/etc/device_features/popsicle.xml (d3fb79c4) and
             odm/etc/camera/popsicle/bokehsettings.json (034b458b)"""
import difflib, hashlib, os, sys, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
files_dir, stock_dir, plugin, sui, out = sys.argv[1:6]
MODS = [  # path in zip, source, expected md5
    ('system_ext/priv-app/Settings/Settings.apk', None, '7bd0237c34c5375ef8b390465d09f662'),
    ('system_ext/app/PowerKeeper/PowerKeeper.apk', None, '95e85998a4cd2c4bfa05e7bae6781854'),
    ('system_ext/priv-app/MiuiSystemUI/MiuiSystemUI.apk', sui, '51f811028c6b2757ffec98b30114defc'),
    ('product/priv-app/MISettings/MISettings.apk', None, '107448df7ffadd9e6b9e1cab84882c12'),
    ('product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk', plugin, '88d4face45ea022c11268a75749db8b7'),
    ('product/etc/device_features/popsicle.xml', None, '535d757b38a5a3760f0d117f9efc94e7'),
    ('odm/etc/audio_policy_engine_stream_volumes_mi.xml', None, 'f8ef355ae45dd74e3904a90ffb3d18b2'),
    ('odm/etc/camera/popsicle/bokehsettings.json', None, '81b4eb8586912013be1e05b6fd95bb14'),
]
STOCK = {'product/etc/device_features/popsicle.xml': 'd3fb79c4947384e07d8d577507f55a91',
         'odm/etc/camera/popsicle/bokehsettings.json': '034b458b0a7b3d59aaafc65dbc54023d'}
md5 = lambda b: hashlib.md5(b).hexdigest()


def add(z, name, data, stored=False):
    zi = zipfile.ZipInfo(name, date_time=(2026, 12, 20, 0, 0, 0))
    zi.external_attr = 0o100644 << 16
    zi.compress_type = zipfile.ZIP_STORED if stored else zipfile.ZIP_DEFLATED
    z.writestr(zi, data)


lines = []
with zipfile.ZipFile(out, 'w') as z:
    for name in ('README_EN.txt', 'README_RU.txt'):
        add(z, name, open(os.path.join(HERE, name), 'rb').read())
    for path, src, want in MODS:
        data = open(src or os.path.join(files_dir, path), 'rb').read()
        assert md5(data) == want, (path, md5(data))
        add(z, path, data, stored=path.endswith('.apk'))
        lines.append('%s  %s' % (want, path))
    for path, want in STOCK.items():
        old = open(os.path.join(stock_dir, path), 'rb').read()
        assert md5(old) == want, (path, md5(old))
        new = open(os.path.join(files_dir, path), 'rb').read()
        d = difflib.unified_diff(old.decode().splitlines(True), new.decode().splitlines(True),
                                 'a/' + path, 'b/' + path)
        add(z, 'patches/%s.diff' % os.path.basename(path), ''.join(d).encode())
    add(z, 'patches/build.prop.add.txt',
        b'# add to product/etc/build.prop (AI image processing: SR / MEMC)\n'
        b'debug.config.media.video.ais.support=true\n'
        b'debug.config.media.video.frc.support=true\n')
    notes = open(os.path.join(HERE, '..', 'PATCHES.md'), encoding='utf-8').read()
    notes = notes.split('\n## Image build')[0].rstrip() + '\n'
    add(z, 'TECHNICAL_NOTES.md', notes.encode())
    add(z, 'md5.txt', ('\n'.join(lines) + '\n').encode())
print(out, md5(open(out, 'rb').read()), os.path.getsize(out))
