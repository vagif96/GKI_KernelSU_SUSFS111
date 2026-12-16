#!/usr/bin/env python3
"""Dynamic island a little higher (v2): patch our power-menu plugin (5b20ba41).

DynamicIslandBaseContentView.calculateBigIslandY() works out the island's top
margin (islandViewMarginTop) as max(cutoutY - islandHeight/2, island_mini_y);
the small, big and expanded island and their animations all read that field.
v1 lowered cutoutY instead; it also moved the "shrink into camera" shape and
the clamp to island_mini_y could eat the lift, so it looked like a size change.
v2 leaves cutoutY alone and subtracts Settings.System "hos_island_offset" dp
(default 6 when unset; 0 = stock) from the final top margin, never below 0,
via a new private method hosLift(I)I that also logs "HosIsland: top A -> B px".
Only classes2.dex changes; everything else is byte-identical.

usage: build_island_offset.py <plugin_5b20ba41.apk> <smali-tools-dir> <out.apk>
"""
import hashlib, os, shutil, subprocess, sys, tempfile, zipfile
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
C = 'Lmiui/systemui/dynamicisland/window/content/DynamicIslandBaseContentView;'
f = os.path.join(w, 's', 'miui/systemui/dynamicisland/window/content/DynamicIslandBaseContentView.smali')
t = open(f).read()
old = ('    :cond_100\n    :goto_100\n    iput v2, p0, %s->islandViewMarginTop:I\n' % C)
assert t.count(old) == 1 and t.count('->islandViewMarginTop:I\n') >= 2
assert 'hosLift' not in t and '.registers 11' in t.split('.method public final calculateBigIslandY()V')[1][:40]
new = ('    :cond_100\n    :goto_100\n    invoke-direct {p0, v2}, %s->hosLift(I)I\n\n'
       '    move-result v2\n\n    iput v2, p0, %s->islandViewMarginTop:I\n' % (C, C))
t = t.replace(old, new)
t = t.rstrip('\n') + '\n\n' + open(os.path.join(HERE, 'smali', 'DynamicIslandBaseContentView.hosLift.smali')).read()
open(f, 'w').write(t)
java('smali', 'a', '--api', '34', '-o', os.path.join(w, 'new2.dex'), os.path.join(w, 's'))
res = apk_patch.rebuild_zip(src, {'classes2.dex': open(os.path.join(w, 'new2.dex'), 'rb').read()}, [])
open(out, 'wb').write(res)
shutil.rmtree(w)
print(out, len(res), hashlib.md5(res).hexdigest())
