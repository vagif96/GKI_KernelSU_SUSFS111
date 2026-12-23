#!/usr/bin/env python3
"""Shared helpers for building the Settings icons (used by ../hyperos_settings_icons/build.py):
downloads apktool (for aapt2) and @mdi/js, reads MDI glyph paths and writes the HyperOS-style
vector drawable (coloured squircle + white glyph)."""
import json
import os
import subprocess
import zipfile

APKTOOL_URL = "https://github.com/iBotPeaches/Apktool/releases/download/v2.10.0/apktool_2.10.0.jar"
SIGNER_URL = "https://github.com/patrickfav/uber-apk-signer/releases/download/v1.3.0/uber-apk-signer-1.3.0.jar"
MDI_VERSION = "7.4.47"


def run(cmd, **kw):
    print("+", " ".join(cmd) if isinstance(cmd, list) else cmd, flush=True)
    return subprocess.run(cmd, check=True, **kw)


def fetch(url, dst):
    if not os.path.exists(dst):
        run(["curl", "-fsSL", "-o", dst, url])
    return dst


def tools(work):
    tdir = os.path.join(work, "tools")
    os.makedirs(tdir, exist_ok=True)
    apktool = fetch(APKTOOL_URL, os.path.join(tdir, "apktool.jar"))
    signer = fetch(SIGNER_URL, os.path.join(tdir, "uber-apk-signer.jar"))
    aapt2 = os.path.join(tdir, "aapt2")
    if not os.path.exists(aapt2):
        with zipfile.ZipFile(apktool) as z, open(aapt2, "wb") as f:
            f.write(z.read("prebuilt/linux/aapt2_64"))
        os.chmod(aapt2, 0o755)
    mdi = os.path.join(tdir, "mdi")
    if not os.path.exists(os.path.join(mdi, "node_modules", "@mdi", "js")):
        os.makedirs(mdi, exist_ok=True)
        run(["npm", "install", "--prefix", mdi, f"@mdi/js@{MDI_VERSION}"], stdout=subprocess.DEVNULL)
    return apktool, signer, aapt2, mdi


def mdi_paths(mdi, names):
    js = ("const m=require(%s);const o={};for(const n of %s){if(!m[n])throw new Error('no '+n);o[n]=m[n]}"
          "console.log(JSON.stringify(o))") % (
        json.dumps(os.path.join(mdi, "node_modules", "@mdi", "js")), json.dumps(sorted(names)))
    return json.loads(subprocess.check_output(["node", "-e", js]))


def squircle(size=28.0):
    # Continuous-corner rounded square, same proportions as HyperOS settings icons.
    s, a, b, c = size, 11.95, 7.77, 5.68
    k1, k2 = 0.81, 4.08
    return (f"M0,{a}C0,{b} 0,{c} {k1},{k2}C1.53,2.67 2.67,1.53 {k2},{k1}C{c},0 {b},0 {a},0"
            f"H{s - a}C{s - b},0 {s - c},0 {s - k2},{k1}C{s - 2.67},1.53 {s - 1.53},2.67 {s - k1},{k2}"
            f"C{s},{c} {s},{b} {s},{a}V{s - a}C{s},{s - b} {s},{s - c} {s - k1},{s - k2}"
            f"C{s - 1.53},{s - 2.67} {s - 2.67},{s - 1.53} {s - k2},{s - k1}C{s - c},{s} {s - b},{s} {s - a},{s}"
            f"H{a}C{b},{s} {c},{s} {k2},{s - k1}C2.67,{s - 1.53} 1.53,{s - 2.67} {k1},{s - k2}"
            f"C0,{s - c} 0,{s - b} 0,{s - a}Z")


def vector(color, glyph):
    return f"""<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="28dp" android:height="28dp"
    android:viewportWidth="28" android:viewportHeight="28">
    <path android:fillColor="{color}" android:pathData="{squircle()}" />
    <group android:translateX="6" android:translateY="6" android:scaleX="0.6667" android:scaleY="0.6667">
        <path android:fillColor="#ffffffff" android:pathData="{glyph}" />
    </group>
</vector>
"""
