#!/usr/bin/env python3
"""Pack hos_bake.zip (island + status bar icons into the system) and hos_unbake.zip (back to stock).
Each zip works both ways: installed in the KernelSU manager (customize.sh, stops itself, no
module is left) and flashed in recovery (update-binary). The work is the same (core.sh).

usage: make_zip.py <plugin_v4.apk> <plugin_5b20ba41.apk> <MiuiSystemUI_eb9616fe.apk> <out-dir>
  plugin v4 = hos4_tools/plugin_patches/build_island_offset.py <5b20ba41> <tools> <out> 4"""
import hashlib, os, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sui_patch  # noqa: E402

P_V4 = '88d4face45ea022c11268a75749db8b7'
P_V3 = 'd2aef3bd091fa501b6c13f1f07ec00af'
P_V2 = '73409ee2746a291c3662ba9313d6095c'
P_0 = '5b20ba4144f2f67b8a78f60b8f8375e7'
P_OLD = '661f510b60c5735cf2b9962e05c3df4f 442d79f2c8327526fa9b3997c2f60ffb 911dd461e675d81d2f7d4f5953585f3e'
S_0 = sui_patch.STOCK
DP = 20

v4, p0, sui, outdir = sys.argv[1:5]
md5 = lambda b: hashlib.md5(b).hexdigest()
v4b, p0b, suib = (open(f, 'rb').read() for f in (v4, p0, sui))
assert md5(v4b) == P_V4, 'not plugin v4'
assert md5(p0b) == P_0, 'not plugin 5b20ba41'
assert md5(suib) == S_0, 'not MiuiSystemUI eb9616fe'
patched, writes = sui_patch.build(suib, DP)
S_1 = md5(patched)
frro = open(os.path.join(HERE, '..', 'hos_island', 'module', 'frro.jar'), 'rb').read()

MODES = {
    'bake': dict(plugin=v4b, p_new=P_V4, id='hos_bake', title_ru='Остров и значки: вшить в систему',
                 title_en='island + icons into the system',
                 desc='Один раз при установке: плагин острова v4 (подъём 4 dp, без минутного сдвига) в product '
                      'и подъём значков строки состояния +10 dp прямо в SystemUI. Модуль hos_island после этого '
                      'не нужен и удаляется без отката. Сам архив модулем не ставится.'),
    'undo': dict(plugin=p0b, p_new=P_0, id='hos_unbake', title_ru='Остров и значки: откат к стоку',
                 title_en='island + icons back to stock',
                 desc='Один раз при установке: плагин 5b20ba41 (меню питания, остров как в стоке) и SystemUI '
                      'без подъёма значков. Сам архив модулем не ставится.'),
}


def add(z, name, blob, exe=False):
    zi = zipfile.ZipInfo(name, date_time=(2026, 12, 19, 0, 0, 0))
    zi.external_attr = (0o100755 if exe else 0o100644) << 16
    zi.compress_type = zipfile.ZIP_DEFLATED
    z.writestr(zi, blob)


def text(name):
    return open(os.path.join(HERE, name), 'rb').read()


os.makedirs(outdir, exist_ok=True)
for mode, m in MODES.items():
    mode_sh = ('# made by make_zip.py\nHOS_MODE=%s\nTITLE_RU="%s"\nTITLE_EN="%s"\nP_NEW=%s\n'
               'P_V4=%s\nP_V3=%s\nP_V2=%s\nP_0=%s\nP_OLD="%s"\nS_0=%s\nS_1=%s\nDIP=%d.0dip\n'
               % (mode, m['title_ru'], m['title_en'], m['p_new'], P_V4, P_V3, P_V2, P_0, P_OLD, S_0, S_1, DP))
    prop = ('id=%s\nname=%s\nversion=v1\nversionCode=1\nauthor=hos4\ndescription=%s\n'
            % (m['id'], m['title_ru'], m['desc']))
    out = os.path.join(outdir, '%s.zip' % ('hos_bake' if mode == 'bake' else 'hos_unbake'))
    with zipfile.ZipFile(out, 'w') as z:
        add(z, 'META-INF/com/google/android/update-binary', text('update-binary'), True)
        add(z, 'META-INF/com/google/android/updater-script', b'#FLASHAFTERUPDATEV2\n')
        add(z, 'module.prop', prop.encode())
        add(z, 'customize.sh', text('customize.sh'), True)
        add(z, 'core.sh', text('core.sh'), True)
        add(z, 'mode.sh', mode_sh.encode(), True)
        add(z, 'sui.map', ''.join('%s %d\n' % (n, off) for n, off, _, _ in writes).encode())
        for n, _, old, new in writes:
            add(z, n + '.old', old)
            add(z, n + '.new', new)
        add(z, 'MIUISystemUIPlugin.apk', m['plugin'])
        add(z, 'frro.jar', frro)
    print(out, md5(open(out, 'rb').read()), 'SystemUI patched', S_1)
