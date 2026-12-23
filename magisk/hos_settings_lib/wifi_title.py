#!/usr/bin/env python3
"""Wi-Fi share QR screen: one title instead of two.

The activity draws the MIUI title and the AOSP GlifLayout draws its own header with the same text.
The header becomes INVISIBLE (not GONE: the summary would slide under the MIUI title).

usage: wifi_title.py <Settings.apk> <out.apk> <workdir> <jars dir (smali/baksmali 2.5.2)>"""
import glob, os, subprocess, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import apk_patch as A  # noqa: E402

DEX = 'classes4.dex'
CLS = 'com/android/settings/wifi/dpp/WifiDppQrCodeGeneratorFragment.smali'
GLIF = 'Lcom/google/android/setupdesign/GlifLayout;'
AT = '''    sget v1, Lcom/android/settings/R$id;->wifi_dpp_layout:I
'''
# p1 is the fragment's root view (the base class casts the same view to GlifLayout);
# v1 is overwritten by the next instruction and v2 is not read any more
ADD = f'''    move-object v1, p1

    check-cast v1, {GLIF}

    invoke-virtual {{v1}}, {GLIF}->getHeaderTextView()Landroid/widget/TextView;

    move-result-object v1

    const/4 v2, 0x4

    invoke-virtual {{v1, v2}}, Landroid/widget/TextView;->setVisibility(I)V

'''


def java(jars, main, *a):
    subprocess.run(['java', '-Xmx3g', '-cp', ':'.join(glob.glob(jars + '/*.jar')), main, *a], check=True)


def main(src, out, work, jars):
    os.makedirs(work, exist_ok=True)
    dex, sm, new = (os.path.join(work, x) for x in (DEX, 'smali', 'new.dex'))
    with zipfile.ZipFile(src) as z:
        open(dex, 'wb').write(z.read(DEX))
    java(jars, 'org.jf.baksmali.Main', 'd', '-a', '34', '-o', sm, dex)
    p = os.path.join(sm, CLS)
    s = open(p).read()
    m = s.index('.method public onViewCreated(')
    e = s.index('.end method', m)
    body = s[m:e]
    assert ADD not in s, 'already patched'
    assert body.count(AT) == 1, 'unexpected onViewCreated'
    s = s[:m] + body.replace(AT, ADD + AT) + s[e:]
    open(p, 'w').write(s)
    java(jars, 'org.jf.smali.Main', 'a', '-a', '34', '-o', new, sm)
    data = open(new, 'rb').read()
    open(out, 'wb').write(A.rebuild_zip(open(src, 'rb').read(), {DEX: data}, []))


if __name__ == '__main__':
    main(*sys.argv[1:5])
