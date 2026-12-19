#!/usr/bin/env python3
"""Dynamic island a little higher (v3): patch our power-menu plugin (5b20ba41).

DynamicIslandBaseContentView.calculateBigIslandY() works out the island's top
margin (islandViewMarginTop) as max(cutoutY - islandHeight/2, island_mini_y);
the small, big and expanded island and their animations all read that field.
v1 lowered cutoutY instead; it also moved the "shrink into camera" shape and
the clamp to island_mini_y could eat the lift, so it looked like a size change.
v2 leaves cutoutY alone and subtracts Settings.System "hos_island_offset" dp
(default 6 when unset; 0 = stock) from the final top margin, never below 0,
via a new private method hosLift(I)I that also logs "HosIsland: top A -> B px".
v3 adds: SystemUI's OLED burn-in guard sends the island a shift every minute
(4 px left, up, right, down in turn: AvoidScreenBurnInHelper.updateViewForAvoidingScreenBurnIn),
which looked like the island dropping by itself. A new static hosBurn(View, I)Z reads
Settings.System "hos_island_burn" (default 0 = island stays put, 1 = stock shift) and logs
"HosIsland: burn-in shift N ignored"; the reset (-1) still runs. Status bar icons keep the
system's own shift (that part lives in SystemUI, not in the plugin).
v4 (19.12, baked into the system without the module): the same code, only the default lift
when hos_island_offset is unset is 4 dp instead of 6 (5th argument; 6 rebuilds v3 d2aef3bd).
Only classes2.dex changes; everything else is byte-identical.

usage: build_island_offset.py <plugin_5b20ba41.apk> <smali-tools-dir> <out.apk> [default_lift_dp=6]
"""
import hashlib, os, shutil, subprocess, sys, tempfile, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'hos_settings_lib'))
import apk_patch  # noqa: E402

base, tools, out = sys.argv[1:4]
LIFT = int(sys.argv[4]) if len(sys.argv) > 4 else 6
assert 0 <= LIFT <= 7, 'const/4 range'
src = open(base, 'rb').read()
assert hashlib.md5(src).hexdigest() == '5b20ba4144f2f67b8a78f60b8f8375e7', 'not our plugin 5b20ba41'
jars = ['dexlib2-2.5.2.jar', 'util-2.5.2.jar', 'guava-28.1-jre.jar', 'jcommander-1.78.jar',
        'antlr-runtime-3.5.2.jar', 'ST4-4.0.8.jar']
def lift_smali():
    t = open(os.path.join(HERE, 'smali', 'DynamicIslandBaseContentView.hosLift.smali')).read()
    o = '    const/4 v3, 0x6\n'
    assert t.count(o) == 1
    return t.replace(o, '    const/4 v3, 0x%x\n' % LIFT)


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
t = t.rstrip('\n') + '\n\n' + lift_smali()
open(f, 'w').write(t)
# v3: burn-in shift of the island off unless hos_island_burn = 1
B = 'Lmiui/systemui/dynamicisland/display/AvoidScreenBurnInHelper;'
f = os.path.join(w, 's', 'miui/systemui/dynamicisland/display/AvoidScreenBurnInHelper.smali')
t = open(f).read()
m = t.split('.method public final updateViewForAvoidingScreenBurnIn(')[1].split('.end method')[0]
old = ('    const/4 v0, -0x1\n\n    if-eq p2, v0, :cond_46\n\n    const/4 v0, 0x1\n\n    if-eqz p2, :cond_42\n')
assert m.count(old) == 1 and '.registers 5' in m[:120] and ':cond_49\n' in m and 'hosBurn' not in t
new = ('    const/4 v0, -0x1\n\n    if-eq p2, v0, :cond_46\n\n'
       '    invoke-static {p1, p2}, %s->hosBurn(Landroid/view/View;I)Z\n\n'
       '    move-result v0\n\n    if-eqz v0, :cond_49\n\n'
       '    const/4 v0, 0x1\n\n    if-eqz p2, :cond_42\n' % B)
t = t.replace(m, m.replace(old, new))
t = t.rstrip('\n') + '\n\n' + open(os.path.join(HERE, 'smali', 'AvoidScreenBurnInHelper.hosBurn.smali')).read()
open(f, 'w').write(t)
java('smali', 'a', '--api', '34', '-o', os.path.join(w, 'new2.dex'), os.path.join(w, 's'))
res = apk_patch.rebuild_zip(src, {'classes2.dex': open(os.path.join(w, 'new2.dex'), 'rb').read()}, [])
open(out, 'wb').write(res)
shutil.rmtree(w)
print(out, len(res), hashlib.md5(res).hexdigest())
