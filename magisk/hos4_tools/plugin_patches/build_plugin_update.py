#!/usr/bin/env python3
"""Power menu on top of the port author's plugin update (data app 183025701).

The update differs from the stock plugin only in the power menu package
(com/android/systemui/miui/globalactions: new single-slider dialog) and in
classes2 (dynamic island style).  Result = our working plugin (442d79f2) with
  * classes.dex : our globalactions package (3 sliders, recovery / fastboot) put into
                  the update's classes.dex, helper class named HosRebootTask
  * classes2.dex: from the update (dynamic island changes)
  * AndroidManifest.xml: from the update, versionCode +1 (183025702), so the package
                  manager drops the data update on the next boot
  * resources.arsc, icons, v1 signature: from our plugin (Xiaomi certificate, no v2 block)

usage: build_plugin_update.py <update.apk> <our_plugin_442d79f2.apk> <smali-tools-dir> <out.apk>
"""
import hashlib, os, re, shutil, struct, subprocess, sys, tempfile, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'hos_settings_lib'))
import apk_patch  # noqa: E402

G = 'com/android/systemui/miui/globalactions'
upd, mod, tools, out = sys.argv[1:5]
assert hashlib.md5(open(mod, 'rb').read()).hexdigest() == '442d79f2c8327526fa9b3997c2f60ffb', 'not our plugin'
jars = ['dexlib2-2.5.2.jar', 'util-2.5.2.jar', 'guava-28.1-jre.jar', 'jcommander-1.78.jar',
        'antlr-runtime-3.5.2.jar', 'ST4-4.0.8.jar']
def java(tool, *args):
    cp = os.pathsep.join(os.path.join(tools, j) for j in [tool + '-2.5.2.jar'] + jars)
    subprocess.run(['java', '-cp', cp, 'org.jf.%s.Main' % tool] + list(args), check=True)

w = tempfile.mkdtemp()
zu, zm = zipfile.ZipFile(upd), zipfile.ZipFile(mod)
for name, z in (('u.dex', zu), ('m.dex', zm)):
    open(os.path.join(w, name), 'wb').write(z.read('classes.dex'))
java('baksmali', 'd', '-o', os.path.join(w, 'u'), os.path.join(w, 'u.dex'))
java('baksmali', 'd', '-o', os.path.join(w, 'm'), os.path.join(w, 'm.dex'))
shutil.rmtree(os.path.join(w, 'u', G))
shutil.copytree(os.path.join(w, 'm', G), os.path.join(w, 'u', G))
old = [f for f in os.listdir(os.path.join(w, 'u', G)) if f.endswith('RebootTask.smali') and not f.startswith('Hos')]
assert len(old) == 1
os.remove(os.path.join(w, 'u', G, old[0]))
shutil.copy(os.path.join(HERE, 'smali', 'HosRebootTask.smali'), os.path.join(w, 'u', G, 'HosRebootTask.smali'))
dlg = os.path.join(w, 'u', G, 'MiuiGlobalActionsDialog.smali')
t = open(dlg).read().replace('%s/%s;' % (G, old[0][:-6]), '%s/HosRebootTask;' % G)
open(dlg, 'w').write(t)
shutil.copy(os.path.join(w, 'm', 'miui/systemui/PluginApplication.smali'),
            os.path.join(w, 'u', 'miui/systemui/PluginApplication.smali'))
java('smali', 'a', '--api', '34', '-o', os.path.join(w, 'new.dex'), os.path.join(w, 'u'))

man = zu.read('AndroidManifest.xml')
a, b = struct.pack('<I', 183025701), struct.pack('<I', 183025702)
assert man.count(a) == 1
man = man.replace(a, b)
res = apk_patch.rebuild_zip(open(mod, 'rb').read(), {
    'classes.dex': open(os.path.join(w, 'new.dex'), 'rb').read(),
    'classes2.dex': zu.read('classes2.dex'),
    'AndroidManifest.xml': man}, [])
open(out, 'wb').write(res)
shutil.rmtree(w)
print(out, len(res), hashlib.md5(res).hexdigest())
