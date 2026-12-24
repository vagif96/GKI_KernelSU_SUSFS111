#!/usr/bin/env python3
"""Pack hos_fix34.zip (status bar icons + one Wi-Fi QR title into the RW 3.4 system) and
hos_unfix34.zip (back).  Each works in the root manager (stops itself, no module) and in recovery.
usage: make_zip.py <DevicesOverlay.apk aba17c98> <Settings.apk 7bd0237c> <new classes4.dex> <out-dir>
  classes4.dex = <workdir>/new.dex of hos_settings_lib/wifi_title.py
  out-dir also gets both whole patched APKs (for a repack)"""
import hashlib, os, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
for p in ('hos_bake', 'hos_settings_lib'):
    sys.path.insert(0, os.path.join(HERE, '..', '..', p))
import apk_patch as A  # noqa: E402
import dov_patch  # noqa: E402

dov, st, dex, outdir = sys.argv[1:5]
rd = lambda f: open(f, 'rb').read()
md5 = lambda b: hashlib.md5(b).hexdigest()
d0, s0 = rd(dov), rd(st)
assert md5(s0) == '7bd0237c34c5375ef8b390465d09f662', 'not our Settings v8'
d1, writes = dov_patch.build(d0)
app = A.append_zip(s0, 'classes4.dex', rd(dex))
s1 = s0 + app
os.makedirs(outdir, exist_ok=True)
open(os.path.join(outdir, 'DevicesOverlay.apk'), 'wb').write(d1)
open(os.path.join(outdir, 'Settings.apk'), 'wb').write(s1)
dmap = ''.join('w%d %d\n' % (i, w[0]) for i, w in enumerate(writes)).encode()
dsum = md5(dmap + b''.join(w[1] for w in writes) + b''.join(w[2] for w in writes))


def add(z, name, blob, exe=False):
    zi = zipfile.ZipInfo(name, date_time=(2026, 12, 24, 0, 0, 0))
    zi.external_attr = (0o100755 if exe else 0o100644) << 16
    zi.compress_type = zipfile.ZIP_DEFLATED
    z.writestr(zi, blob)


for mode, name, ru, en in (('fix', 'hos_fix34', 'Значки строки состояния и заголовок Wi-Fi', 'status bar icons + Wi-Fi title'),
                           ('undo', 'hos_unfix34', 'Значки и заголовок Wi-Fi: откат', 'icons + Wi-Fi title: undo')):
    out = os.path.join(outdir, name + '.zip')
    with zipfile.ZipFile(out, 'w') as z:
        add(z, 'META-INF/com/google/android/update-binary', rd(os.path.join(HERE, 'update-binary')), True)
        add(z, 'META-INF/com/google/android/updater-script', b'#FLASHAFTERUPDATEV2\n')
        add(z, 'module.prop', ('id=%s\nname=%s\nversion=v1\nversionCode=1\nauthor=hos4\ndescription=Один раз при '
                               'установке правит DevicesOverlay.apk и Settings.apk в самой системе. Модулем не ставится.\n' % (name, ru)).encode())
        for f in ('customize.sh', 'core.sh'):
            add(z, f, rd(os.path.join(HERE, f)), True)
        add(z, 'mode.sh', ('HOS_MODE=%s\nTITLE_RU="%s"\nTITLE_EN="%s"\nDOV_0=%s\nDOV_1=%s\nDOV_SUM=%s\nSET_0=%s\nSET_1=%s\n'
                           'SET_SIZE=%d\nAPP_MD5=%s\n' % (mode, ru, en, md5(d0), md5(d1), dsum, md5(s0), md5(s1), len(s0), md5(app))).encode(), True)
        add(z, 'dov.map', dmap)
        for i, w in enumerate(writes):
            add(z, 'w%d.old' % i, w[1])
            add(z, 'w%d.new' % i, w[2])
        add(z, 'append.bin', app)
        add(z, 'frro.jar', rd(os.path.join(HERE, '..', '..', 'hos_island', 'module', 'frro.jar')))
    print(out, md5(rd(out)), os.path.getsize(out))
print('DevicesOverlay', md5(d1), 'Settings', md5(s1), len(s1))
