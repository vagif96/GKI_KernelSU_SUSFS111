#!/usr/bin/env python3
"""Dynamic island a little higher: patch our power-menu plugin (5b20ba41).

The island is placed centred on the front camera: SystemUI hands the plugin the
camera centre (cutoutY) and the plugin stores it in
DynamicIslandSizeRepository.updateCutoutY(F).  The patched method subtracts
Settings.System "hos_island_offset" dp (default 4 when the key is unset; 0 = stock
position) before storing it, so the island and its touch area move up together.
Only classes2.dex changes (this one method); everything else is byte-identical.

usage: build_island_offset.py <plugin_5b20ba41.apk> <smali-tools-dir> <out.apk>
"""
import hashlib, os, re, shutil, subprocess, sys, tempfile, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'hos_settings_lib'))
import apk_patch  # noqa: E402

base, tools, out = sys.argv[1:4]
src = open(base, 'rb').read()
assert hashlib.md5(src).hexdigest() == '5b20ba4144f2f67b8a78f60b8f8375e7', 'not our plugin 5b20ba41'
jars = ['dexlib2-2.5.2.jar', 'util-2.5.2.jar', 'guava-28.1-jre.jar', 'jcommander-1.78.jar',
        'antlr-runtime-3.5.2.jar', 'ST4-4.0.8.jar']
def java(tool, *args):
    cp = os.pathsep.join(os.path.join(tools, j) for j in [tool + '-2.5.2.jar'] + jars)
    subprocess.run(['java', '-cp', cp, 'org.jf.%s.Main' % tool] + list(args), check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

w = tempfile.mkdtemp()
open(os.path.join(w, 'c2.dex'), 'wb').write(zipfile.ZipFile(base).read('classes2.dex'))
java('baksmali', 'd', '-o', os.path.join(w, 's'), os.path.join(w, 'c2.dex'))
f = os.path.join(w, 's', 'miui/systemui/dynamicisland/data/repository/DynamicIslandSizeRepository.smali')
t = open(f).read()
pat = re.compile(r'\.method public final updateCutoutY\(F\)V\n.*?\.end method', re.S)
assert len(pat.findall(t)) == 1
assert '->_cutoutY:Lj1/E;' in t and '.field private final context:Landroid/content/Context;' in t
new_m = open(os.path.join(HERE, 'smali', 'DynamicIslandSizeRepository.updateCutoutY.smali')).read().strip()
open(f, 'w').write(pat.sub(lambda m: new_m, t))
java('smali', 'a', '--api', '34', '-o', os.path.join(w, 'new2.dex'), os.path.join(w, 's'))
res = apk_patch.rebuild_zip(src, {'classes2.dex': open(os.path.join(w, 'new2.dex'), 'rb').read()}, [])
open(out, 'wb').write(res)
shutil.rmtree(w)
print(out, len(res), hashlib.md5(res).hexdigest())
