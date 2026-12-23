#!/usr/bin/env python3
"""HyperOS "Apps using high refresh rate" also in the adaptive refresh rate mode.

Xiaomi's own per-app screen (Settings > Display > Refresh rate > "Apps using high
refresh rate": a switch per app, stored in PowerKeeper's highRefreshRateTable) only
exists in the "Custom" (fixed 120/144 Hz) mode.  Two small dex patches make it work
in "Default (recommended)" (adaptive / smart) mode too:

MiSettings  (com.xiaomi.misettings, NewRefreshRateFragment)
    the method that shows/hides the "high_refresh_options" entry is told "show"
    also when smart mode is on (same remaining conditions as Xiaomi's: the feature
    switch custom_mode_switch is set and Performance mode is off).

PowerKeeper (com.miui.powerkeeper, DisplayFrameSetting)
    in smart mode the per-app map used for the foreground app (mTopApps) becomes
    Xiaomi's smart map (mTopSmartApps) without its caps below 120 Hz (Xiaomi limits e.g.
    ~190 apps such as WhatsApp to 90 Hz, preinstalled YouTube to 60 Hz there), + the user's
    switched-off apps (mCustomApps, 60 Hz).  Apps left on stay adaptive, up to the
    panel's maximum; only camera and call screens keep Xiaomi's values (hosHzKeep).  updateCustomDataBase
    (called when a switch is flipped) no longer replaces the smart map with the
    custom one in smart mode.

    Xiaomi's cloud video-app lists (fps_top_video_pkg "video mode" 60 Hz, video idle, short video,
    video_lower_fps) are ignored for the foreground app, so e.g. YouTube follows the per-app switch
    too (switch an app off to get 60 Hz).

v6: the in-memory 60 Hz list is always exactly highRefreshRateTable (a ContentObserver on the
table re-reads it after every switch flip, so no reboot is needed), and PowerKeeper never writes
that table itself any more (Xiaomi's cloud 60 Hz / video lists and package install/update events
no longer switch apps off) - see instant_table_sync().

The feature itself is enabled by PowerKeeper misc "custom_switch" =
{"fucSwitch":"true"} (done by the module, no patch needed for that).

Obfuscated names in MiSettings are found by content (is_smart_fps, speed_mode,
custom_mode_switch), so the same script works for other HyperOS 3 builds.

Usage: python3 build.py --powerkeeper PowerKeeper.apk --misettings MiSettings.apk --out DIR
Writes DIR/PowerKeeper.apk, DIR/MiSettings.apk and DIR/info.txt (md5s).
"""
import argparse
import hashlib
import io
import os
import re
import shutil
import subprocess
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "hos_settings_lib"))
import apk_patch  # noqa: E402

APKTOOL_URL = "https://github.com/iBotPeaches/Apktool/releases/download/v2.10.0/apktool_2.10.0.jar"
DFS = "Lcom/miui/powerkeeper/statemachine/DisplayFrameSetting;"
NRF = "Lcom/xiaomi/misettings/display/RefreshRate/NewRefreshRateFragment;"


def run(cmd):
    print("+", " ".join(cmd), flush=True)
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)


def smali_file(dec, cls):
    rel = cls[1:-1] + ".smali"
    hits = [os.path.join(dec, d, rel) for d in sorted(os.listdir(dec))
            if d.startswith("smali") and os.path.exists(os.path.join(dec, d, rel))]
    if len(hits) != 1:
        sys.exit(f"{cls}: found {len(hits)} times")
    return hits[0]


def methods(text):
    """[(start, end, header)] of every method (end = index after '.end method')."""
    out = []
    for m in re.finditer(r"^\.method [^\n]*$", text, re.M):
        e = text.index(".end method", m.end()) + len(".end method")
        out.append((m.start(), e, m.group(0)))
    return out


def method(text, pattern, must=None):
    found = [(a, b, h) for a, b, h in methods(text) if re.search(pattern, h) and (must is None or must in text[a:b])]
    if len(found) != 1:
        sys.exit(f"method {pattern!r} ({must!r}): found {len(found)}")
    return found[0]


def p0_is_this(body):
    """True if p0 is never written in the method body."""
    return not re.search(r"^\s+(move-result(-object|-wide)?|move-exception|move(-object|-wide)?(/from16|/16)?|"
                         r"const[\w/-]*|[ais]get[\w-]*|new-instance|new-array|instance-of|"
                         r"array-length|[\w-]+-(int|long|float|double)[\w/]*) p0(,|$)", body, re.M)


def first_insn(body):
    """Index (in body) of the first instruction after the .locals line."""
    i = body.index("\n", body.index(".locals")) + 1
    for m in re.finditer(r"^    (\S[^\n]*)$", body[i:], re.M):
        if not m.group(1).startswith((".", "#", ":")):
            return i + m.start()
    sys.exit("no instruction")


# ------------------------------------------------------------------ PowerKeeper

HELPERS = f"""
.method private hosHzMerged()Landroid/util/ArrayMap;
    .locals 6

    # HOSHZ: Xiaomi's smart per-app map without its caps below 120 Hz for ALL apps (switched on =
    # high refresh rate allowed; only camera and call screens keep Xiaomi's value, see hosHzKeep),
    # + the user's switched-off apps (60 Hz).  Preinstalled apps such as YouTube count as system
    # apps, so a third-party-only rule left them on Xiaomi's 60 Hz.
    new-instance v0, Landroid/util/ArrayMap;

    iget-object v1, p0, {DFS}->mTopSmartApps:Landroid/util/ArrayMap;

    invoke-direct {{v0, v1}}, Landroid/util/ArrayMap;-><init>(Landroid/util/ArrayMap;)V

    invoke-virtual {{v0}}, Landroid/util/ArrayMap;->size()I

    move-result v2

    :hosHz_m_loop
    add-int/lit8 v2, v2, -0x1

    if-ltz v2, :hosHz_m_uncapped

    invoke-virtual {{v0, v2}}, Landroid/util/ArrayMap;->keyAt(I)Ljava/lang/Object;

    move-result-object v3

    invoke-static {{v3}}, {DFS}->hosHzKeep(Ljava/lang/Object;)Z

    move-result v4

    if-nez v4, :hosHz_m_loop

    invoke-virtual {{v0, v2}}, Landroid/util/ArrayMap;->valueAt(I)Ljava/lang/Object;

    move-result-object v4

    instance-of v5, v4, Ljava/lang/Integer;

    if-eqz v5, :hosHz_m_loop

    check-cast v4, Ljava/lang/Integer;

    invoke-virtual {{v4}}, Ljava/lang/Integer;->intValue()I

    move-result v4

    const/16 v5, 0x78

    if-ge v4, v5, :hosHz_m_loop

    invoke-virtual {{v0, v2}}, Landroid/util/ArrayMap;->removeAt(I)Ljava/lang/Object;

    goto :hosHz_m_loop

    :hosHz_m_uncapped

    const-string v1, "true"

    sget-object v2, {DFS}->mIsCustomFpsSwitch:Ljava/lang/String;

    invoke-virtual {{v1, v2}}, Ljava/lang/Object;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :hosHz_m_done

    iget-object v1, p0, {DFS}->mCustomApps:Landroid/util/ArrayMap;

    if-eqz v1, :hosHz_m_done

    invoke-virtual {{v0, v1}}, Landroid/util/ArrayMap;->putAll(Landroid/util/ArrayMap;)V

    :hosHz_m_done
    return-object v0
.end method

.method private hosHzRefresh()V
    .locals 1

    # HOSHZ: in smart mode keep mTopApps = smart map + user's choices
    sget-boolean v0, {DFS}->mIsSmart:Z

    if-eqz v0, :hosHz_r_done

    invoke-direct {{p0}}, {DFS}->hosHzMerged()Landroid/util/ArrayMap;

    move-result-object v0

    iput-object v0, p0, {DFS}->mTopApps:Landroid/util/ArrayMap;

    :hosHz_r_done
    return-void
.end method
.method private static hosHzKeep(Ljava/lang/Object;)Z
    .locals 2

    # HOSHZ: system apps that keep Xiaomi's per-app value (camera preview, call screens)
    instance-of v0, p0, Ljava/lang/String;

    if-eqz v0, :hosHz_k_no

    check-cast p0, Ljava/lang/String;

    const-string v0, "com.android.camera"

    invoke-virtual {{v0, p0}}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-nez v1, :hosHz_k_yes

    const-string v0, "com.android.incallui"

    invoke-virtual {{v0, p0}}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-nez v1, :hosHz_k_yes

    const-string v0, "com.android.phone"

    invoke-virtual {{v0, p0}}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-nez v1, :hosHz_k_yes

    const-string v0, "com.android.server.telecom"

    invoke-virtual {{v0, p0}}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-nez v1, :hosHz_k_yes

    :hosHz_k_no
    const/4 v0, 0x0

    return v0

    :hosHz_k_yes
    const/4 v0, 0x1

    return v0
.end method
"""

def refresh_after_calls(text, name):
    """Call hosHzRefresh right after every call of DFS.<name>: the register that holds
    'this' there is the call's own receiver (checked by the verifier on that call),
    so this does not depend on how the method itself uses p0."""
    pat = re.compile(r"^    invoke-direct(/range)? \{(\w+)(?:,[^}]*| \.\. \w+)?\}, " + re.escape(DFS) + "->" + re.escape(name)
                     + r"\([^)]*\)V$", re.M)
    calls = list(pat.finditer(text))
    if not calls:
        sys.exit(f"no call of {name}")
    for m in reversed(calls):
        ins = f"\n\n    invoke-direct/range {{{m.group(2)} .. {m.group(2)}}}, {DFS}->hosHzRefresh()V"
        text = text[:m.end()] + ins + text[m.end():]
    return text, len(calls)


def patch_powerkeeper_smali(text):
    if "hosHzMerged" in text:
        sys.exit("PowerKeeper already patched")
    for f in ("mTopSmartApps:Landroid/util/ArrayMap;", "mTopApps:Landroid/util/ArrayMap;",
              "mCustomApps:Landroid/util/ArrayMap;", "mIsCustomFpsSwitch:Ljava/lang/String;", "mIsSmart:Z"):
        if f".field " not in text or not re.search(r"^\.field [^\n]*" + re.escape(f), text, re.M):
            sys.exit(f"field {f} missing")
    log = []
    # 1. parseInit: smart mode starts with the merged map
    a, b, h = method(text, r" parseInit\(\)V$")
    body = text[a:b]
    pat = re.compile(r"(    )iget-object (v\d+), p0, " + re.escape(DFS) + r"->mTopSmartApps:Landroid/util/ArrayMap;\n\n"
                     r"    iput-object \2, p0, " + re.escape(DFS) + r"->mTopApps:Landroid/util/ArrayMap;")
    body, n = pat.subn(lambda m: f"    invoke-direct/range {{p0 .. p0}}, {DFS}->hosHzMerged()Landroid/util/ArrayMap;\n\n"
                       f"    move-result-object {m.group(2)}\n\n"
                       f"    iput-object {m.group(2)}, p0, {DFS}->mTopApps:Landroid/util/ArrayMap;", body)
    if n != 1 or not p0_is_this(body):
        sys.exit(f"parseInit: {n} smart assignments")
    text = text[:a] + body + text[b:]
    log.append("parseInit")
    # 2. synthetic setter of mTopApps (used when the mode changes)
    setters = [(a, b, h) for a, b, h in methods(text)
               if re.search(r"static (bridge )?synthetic \w+\(" + re.escape(DFS) + r"Landroid/util/ArrayMap;\)V$", h)
               and re.search(r"iput-object p1, p0, " + re.escape(DFS) + r"->mTopApps:", text[a:b])]
    if len(setters) != 1:
        sys.exit(f"mTopApps setter: found {len(setters)}")
    a, b, h = setters[0]
    text = text[:a] + f"""{h}
    .locals 1

    # HOSHZ: switching to smart mode -> merged map
    iget-object v0, p0, {DFS}->mTopSmartApps:Landroid/util/ArrayMap;

    if-ne p1, v0, :hosHz_q

    invoke-direct {{p0}}, {DFS}->hosHzMerged()Landroid/util/ArrayMap;

    move-result-object p1

    :hosHz_q
    iput-object p1, p0, {DFS}->mTopApps:Landroid/util/ArrayMap;

    return-void
.end method""" + text[b:]
    log.append("setter " + h.split()[-1])
    # 3. updateCustomDataBase: in smart mode refresh instead of replacing the smart map
    a, b, h = method(text, r" updateCustomDataBase\(Ljava/lang/String;\)V$")
    body = text[a:b]
    pat = re.compile(r"    iget-object (p1|v\d+), p0, " + re.escape(DFS) + r"->mCustomApps:Landroid/util/ArrayMap;\n\n"
                     r"    iput-object \1, p0, " + re.escape(DFS) + r"->mTopApps:Landroid/util/ArrayMap;")
    body, n = pat.subn(lambda m: f"    sget-boolean v0, {DFS}->mIsSmart:Z\n\n    if-eqz v0, :hosHz_ucd\n\n"
                       f"    invoke-direct {{p0}}, {DFS}->hosHzRefresh()V\n\n    return-void\n\n    :hosHz_ucd\n" + m.group(0), body)
    if n != 1 or not p0_is_this(body):
        sys.exit(f"updateCustomDataBase: {n} assignments")
    text = text[:a] + body + text[b:]
    log.append("updateCustomDataBase")
    # 4. after the lists are (re)built: refresh
    for name in ("parseTopSmartAppFromDb", "parseTopDefineAppFromDb"):
        text, n = refresh_after_calls(text, name)
        log.append(f"after {name} ({n} calls)")
    # 5. Xiaomi's cloud video-app lists must not override the per-app screen
    text, n = neutralize_video_lists(text)
    log.append(f"video lists off ({n} checks)")
    text = force_custom_switch(text)
    log.append("custom switch forced on")
    text, more = instant_table_sync(text)
    log += more
    text = text.rstrip("\n") + "\n" + HELPERS
    return text, log


HRT = "Lcom/miui/powerkeeper/provider/HighRefreshRateConfigure;->CONTENT_URI:Landroid/net/Uri;"
HOS_OBS = "Lcom/miui/powerkeeper/statemachine/DisplayFrameSetting$HosTableObserver;"

HOS_HELPERS = f"""
.method public hosReload()V
    .locals 8

    # HOS v6: the switched-off apps (mCustomApps, 60 Hz) = exactly the rows of
    # highRefreshRateTable, the table the per-app switches write; then rebuild mTopApps.
    const/4 v7, 0x0

    :try_start_hos_r
    iget-object v0, p0, {DFS}->mContext:Landroid/content/Context;

    invoke-virtual {{v0}}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;

    move-result-object v1

    sget-object v2, {HRT}

    const/4 v3, 0x0

    const/4 v4, 0x0

    const/4 v5, 0x0

    const/4 v6, 0x0

    invoke-virtual/range {{v1 .. v6}}, Landroid/content/ContentResolver;->query(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;

    move-result-object v7

    if-eqz v7, :hos_r_done

    new-instance v0, Landroid/util/ArrayMap;

    invoke-direct {{v0}}, Landroid/util/ArrayMap;-><init>()V

    const/16 v1, 0x3c

    invoke-static {{v1}}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "package_name"

    invoke-interface {{v7, v2}}, Landroid/database/Cursor;->getColumnIndex(Ljava/lang/String;)I

    move-result v2

    if-ltz v2, :hos_r_done

    :hos_r_loop
    invoke-interface {{v7}}, Landroid/database/Cursor;->moveToNext()Z

    move-result v3

    if-eqz v3, :hos_r_fill

    invoke-interface {{v7, v2}}, Landroid/database/Cursor;->getString(I)Ljava/lang/String;

    move-result-object v3

    if-eqz v3, :hos_r_loop

    invoke-virtual {{v0, v3, v1}}, Landroid/util/ArrayMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    goto :hos_r_loop

    :hos_r_fill
    iget-object v2, p0, {DFS}->mCustomApps:Landroid/util/ArrayMap;

    if-eqz v2, :hos_r_done

    invoke-virtual {{v2}}, Landroid/util/ArrayMap;->clear()V

    invoke-virtual {{v2, v0}}, Landroid/util/ArrayMap;->putAll(Landroid/util/ArrayMap;)V
    :try_end_hos_r
    .catch Ljava/lang/Exception; {{:try_start_hos_r .. :try_end_hos_r}} :hos_r_err

    :hos_r_done
    if-eqz v7, :hos_r_refresh

    :try_start_hos_c
    invoke-interface {{v7}}, Landroid/database/Cursor;->close()V
    :try_end_hos_c
    .catch Ljava/lang/Exception; {{:try_start_hos_c .. :try_end_hos_c}} :hos_r_refresh

    :hos_r_refresh
    invoke-direct {{p0}}, {DFS}->hosHzRefresh()V

    return-void

    :hos_r_err
    move-exception v0

    goto :hos_r_done
.end method

.method private hosRegister()V
    .locals 4

    # HOS v6: re-read the table whenever a per-app switch inserts/deletes a row
    :try_start_hos_g
    iget-object v0, p0, {DFS}->mContext:Landroid/content/Context;

    invoke-virtual {{v0}}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;

    move-result-object v0

    sget-object v1, {HRT}

    const/4 v2, 0x1

    new-instance v3, {HOS_OBS}

    invoke-direct {{v3, p0}}, {HOS_OBS}-><init>({DFS})V

    invoke-virtual {{v0, v1, v2, v3}}, Landroid/content/ContentResolver;->registerContentObserver(Landroid/net/Uri;ZLandroid/database/ContentObserver;)V
    :try_end_hos_g
    .catch Ljava/lang/Exception; {{:try_start_hos_g .. :try_end_hos_g}} :hos_g_next

    :hos_g_next
    invoke-virtual {{p0}}, {DFS}->hosReload()V

    return-void
.end method
"""

HOS_OBSERVER_CLASS = f""".class public {HOS_OBS}
.super Landroid/database/ContentObserver;
.source "hos"


.field private final dfs:{DFS}


.method public constructor <init>({DFS})V
    .registers 2

    invoke-direct {{p0, p1}}, Landroid/database/ContentObserver;-><init>(Landroid/os/Handler;)V

    iput-object p1, p0, {HOS_OBS}->dfs:{DFS}

    return-void
.end method


.method public onChange(Z)V
    .registers 3

    iget-object v0, p0, {HOS_OBS}->dfs:{DFS}

    invoke-virtual {{v0}}, {DFS}->hosReload()V

    return-void
.end method
"""


def instant_table_sync(text):
    """v6 ("reads the switches right"), on top of the v5 patch:

    * the 60 Hz list in memory is always exactly highRefreshRateTable (what the per-app switches
      show): hosReload() re-reads it after every list rebuild and, through a ContentObserver on
      the table (hosRegister() from parseInit), right after every switch flip - no reboot needed;
    * PowerKeeper never writes the table itself: the 5 places that seed it with Xiaomi's lists
      (cloud list60 / list60_demophone on first boot or after a data reset, the cloud video list,
      and both "package installed/updated" paths that put e.g. YouTube back to 60 after a Play
      Store update) lose their ContentResolver.insert and the matching mCustomApps.put.
      Removing an uninstalled app's row stays."""
    if "hosHzRefresh()V" not in text or "hosReload" in text:
        sys.exit("instant_table_sync: needs the v5 patch and must run once")
    log = []
    # 1. after parseTopDefineAppFromDb: reload from the table (hosReload ends with hosHzRefresh)
    pat = re.compile(r"(^    invoke-direct(?:/range)? \{(\w+)[^}]*\}, " + re.escape(DFS) +
                     r"->parseTopDefineAppFromDb\([^)]*\)V\n\n)    invoke-direct/range \{\2 \.\. \2\}, " +
                     re.escape(DFS) + r"->hosHzRefresh\(\)V$", re.M)
    text, n = pat.subn(lambda m: m.group(1) + f"    invoke-virtual/range {{{m.group(2)} .. {m.group(2)}}}, {DFS}->hosReload()V", text)
    if n < 2:
        sys.exit(f"instant_table_sync: {n} parseTopDefineAppFromDb calls")
    log.append(f"reload after parseTopDefineAppFromDb ({n})")
    # 2. no seeding: drop insert + the following mCustomApps.put
    ins = re.compile(r"^    invoke-virtual \{\w+, \w+, \w+\}, Landroid/content/ContentResolver;->insert\("
                     r"Landroid/net/Uri;Landroid/content/ContentValues;\)Landroid/net/Uri;\n\n", re.M)
    put_pat = re.compile(r"^    invoke-virtual \{\w+, \w+, \w+\}, Landroid/util/ArrayMap;->put\("
                         r"Ljava/lang/Object;Ljava/lang/Object;\)Ljava/lang/Object;\n", re.M)
    sites = list(ins.finditer(text))
    if len(sites) != 5:
        sys.exit(f"instant_table_sync: {len(sites)} table inserts (expected 5)")
    for m in reversed(sites):
        after = text[m.end():m.end() + 600]
        g = re.match(r"    iget-object (\w+), \w+, " + re.escape(DFS) + r"->mCustomApps:Landroid/util/ArrayMap;\n", after)
        p = put_pat.search(after)
        between = [l for l in after[g.end():p.start()].split("\n") if l.strip()] if g and p else []
        if not g or not p or not p.group(0).startswith(f"    invoke-virtual {{{g.group(1)}, ") or any(
                l.lstrip().startswith((":", ".catch")) or ("invoke-" in l and "Ljava/lang/Integer;->valueOf(I)" not in l)
                for l in between):
            sys.exit("instant_table_sync: insert not followed by mCustomApps.put")
        text = text[:m.start()] + after[:p.start()] + "    # HOS v6: no seeding\n" + after[p.end():] + text[m.end() + 600:]
    log.append("table seeding off (5)")
    # 3. parseInit: observe the table, right after the custom_mode observer
    a, b, h = method(text, r" parseInit\(\)V$")
    body = text[a:b]
    reg = re.compile(r"(    const-string (\w+), \"custom_mode\"\n(?:(?!\.end method)[\s\S])*?"
                     r"    invoke-virtual \{\w+, \2, \w+, \w+\}, Landroid/content/ContentResolver;->registerContentObserver"
                     r"\(Landroid/net/Uri;ZLandroid/database/ContentObserver;\)V\n)")
    body, n = reg.subn(lambda m: m.group(1) + f"\n    invoke-direct/range {{p0 .. p0}}, {DFS}->hosRegister()V\n", body, count=1)
    if n != 1 or not p0_is_this(body):
        sys.exit("instant_table_sync: custom_mode observer not found in parseInit")
    text = text[:a] + body + text[b:]
    log.append("table observer")
    return text.rstrip("\n") + "\n" + HOS_HELPERS, log


VIDEO_LISTS = ("mVideoApps:Landroid/util/ArraySet;", "mVideoIdleApps:Landroid/util/ArraySet;",
               "mVideoLowerFpsApps:Landroid/util/ArraySet;", "mShortVideoApps:Ljava/util/List;")


def force_custom_switch(text):
    """parseCustomModeSwitchFromDb: always use {"fucSwitch":"true"}.

    The stock code turns the per-app refresh-rate list on only when the device is in
    mCustomFpsDeviceArray (popsicle is not) or when the custom_switch flag is set,
    and that flag lives in /data, so it is lost on every format. With this the method
    always writes Settings.System custom_mode_switch = "true", which MiSettings reads.
    """
    a, b, h = method(text, r" parseCustomModeSwitchFromDb\(Ljava/lang/String;\)V$")
    body = text[a:b]
    old = "    :cond_64\n    :goto_64\n"
    if body.count(old) != 1 or ":cond_7a\n" not in body:
        sys.exit("parseCustomModeSwitchFromDb layout changed")
    new = old + '    const-string/jumbo p1, "{\\"fucSwitch\\":\\"true\\"}"\n\n    goto :cond_7a\n\n'
    return text[:a] + body.replace(old, new) + text[b:]


def neutralize_video_lists(text):
    """Xiaomi's cloud video-app lists (fps_top_video_pkg -> mVideoApps "video mode" 60 Hz cookie,
    video idle, short video, video_lower_fps) put e.g. YouTube on 60 Hz whatever the user chose in
    "Apps using high refresh rate".  In the two methods that decide the mode of the foreground app
    (getPkgCookie, notifySFIChange) every `list.contains(pkg)` on these lists is forced to false, so
    only the user's per-app switches apply (switch an app off to get 60 Hz)."""
    total = 0
    for mpat in (r" getPkgCookie\(Ljava/lang/String;\)I$", r" notifySFIChange\(\)V$"):
        a, b, _ = method(text, mpat)
        body = text[a:b]
        out, pos, n = [], 0, 0
        load = re.compile(r"^    [is]get-object (v\d+), (?:p0, )?" + re.escape(DFS) + r"->(" +
                          "|".join(re.escape(f) for f in VIDEO_LISTS) + r")$", re.M)
        for m in load.finditer(body):
            reg = m.group(1)
            call = re.compile(r"^    invoke-(?:virtual|interface) \{" + reg + r", [vp]\d+\}, L[\w/$]+;->contains"
                              r"\(Ljava/lang/Object;\)Z\n\n    move-result (v\d+)$", re.M).search(body, m.end())
            if not call or call.start() - m.end() > 400:
                sys.exit(f"video list {m.group(2)}: contains() not found right after the load")
            res = call.group(1)
            const = "const/4" if int(res[1:]) < 16 else "const/16"
            out.append(body[pos:call.end()] + f"\n\n    {const} {res}, 0x0")
            pos = call.end()
            n += 1
        text = text[:a] + "".join(out) + body[pos:] + text[b:]
        total += n
    # onForegroundChanged (also reached via homeToAppEnd): a video app gets
    # setScreenEffect(pkg, 60, 0xf8).  Only checks whose branch sets the refresh rate are
    # neutralised (the fps setter DFS.setScreenEffect(String,II) comes before any display-effect
    # call DisplayFeatureManager.setScreenEffect(III)); dither/FOSS picture effects stay.
    a, b, _ = method(text, r" onForegroundChanged\(Lmiui/process/ForegroundInfo;\)V$")
    body = text[a:b]
    out, pos, n = [], 0, 0
    fps_set = "DisplayFrameSetting;->setScreenEffect(Ljava/lang/String;II)V"
    effect = "Lmiui/hardware/display/DisplayFeatureManager;->setScreenEffect(III)V"
    load = re.compile(r"^    [is]get-object (v\d+), (?:v\d+, |p0, )?" + re.escape(DFS) + r"->(" +
                      "|".join(re.escape(f) for f in VIDEO_LISTS) + r")$", re.M)
    for m in load.finditer(body):
        reg = m.group(1)
        call = re.compile(r"^    invoke-(?:virtual|interface) \{" + reg + r", [vp]\d+\}, L[\w/$]+;->contains"
                          r"\(Ljava/lang/Object;\)Z\n\n    move-result (v\d+)$", re.M).search(body, m.end())
        if not call or call.start() - m.end() > 400:
            continue
        f1, e1 = body.find(fps_set, call.end()), body.find(effect, call.end())
        if f1 < 0 or (0 <= e1 < f1):
            continue
        res = call.group(1)
        const = "const/4" if int(res[1:]) < 16 else "const/16"
        out.append(body[pos:call.end()] + f"\n\n    {const} {res}, 0x0")
        pos = call.end()
        n += 1
    if n < 1:
        sys.exit("onForegroundChanged: no fps-deciding video-list check found")
    text = text[:a] + "".join(out) + body[pos:] + text[b:]
    total += n
    if total < 1:
        sys.exit("no video-list checks found")
    return text, total


# ------------------------------------------------------------------ MiSettings

def find_helper(dec, needle, extra):
    """public static X(Landroid/content/Context;)Z containing const-string needle."""
    found = []
    for root, _, files in os.walk(dec):
        if "/smali" not in root:
            continue
        for f in files:
            p = os.path.join(root, f)
            t = open(p, encoding="utf-8").read()
            if f'"{needle}"' not in t:
                continue
            cls = re.search(r"^\.class [^\n]*?(L[^;\s]+;)", t, re.M).group(1)
            for a, b, h in methods(t):
                if re.search(r"static \w+\(Landroid/content/Context;\)Z$", h) and f'"{needle}"' in t[a:b] and extra in t[a:b]:
                    found.append(cls + "->" + h.split()[-1])
    if len(found) != 1:
        sys.exit(f"helper for {needle}: {found}")
    return found[0]


def patch_misettings(dec):
    p = smali_file(dec, NRF)
    text = open(p, encoding="utf-8").read()
    if "HOSHZ" in text:
        sys.exit("MiSettings already patched")
    smart = find_helper(dec, "is_smart_fps", "Settings$System;->getInt")
    speed = find_helper(dec, "speed_mode", "Settings$System;->getInt")
    _g = r"\s*(?:\.line \d+\s*)*"  # tolerate apktool .line debug directives between instructions
    m = re.search(r'const-string (v\d+), "custom_mode_switch"' + _g + r'invoke-static \{\w+, \1\}, '
                  r'Landroid/provider/Settings\$System;->getString\(Landroid/content/ContentResolver;Ljava/lang/String;\)Ljava/lang/String;' + _g +
                  r"move-result-object (\w+)" + _g + r"sput-object \2, " + re.escape(NRF) + r"->(\w+):Ljava/lang/String;", text)
    if not m:
        sys.exit("custom_mode_switch field not found")
    sw_field = m.group(3)
    ctx = re.findall(r"^\.field public static (\w+):Landroid/content/Context;$", text, re.M)
    if len(ctx) != 1:
        sys.exit(f"static Context field: {ctx}")
    a, b, h = method(text, r" \w+\(Z\)V$", must='"high_refresh_options"')
    body = text[a:b]
    if "setKey" not in body or int(re.search(r"\.locals (\d+)", body).group(1)) < 2:
        sys.exit("show/hide method has an unexpected shape")
    inj = f"""    # HOSHZ: also show "Apps using high refresh rate" in smart (adaptive) mode
    sget-object v0, {NRF}->{ctx[0]}:Landroid/content/Context;

    invoke-static {{v0}}, {smart}

    move-result v1

    if-eqz v1, :hosHz_show_end

    sget-object v1, {NRF}->{sw_field}:Ljava/lang/String;

    invoke-static {{v1}}, Landroid/text/TextUtils;->isEmpty(Ljava/lang/CharSequence;)Z

    move-result v1

    if-nez v1, :hosHz_show_end

    invoke-static {{v0}}, {speed}

    move-result v1

    if-nez v1, :hosHz_show_end

    const/16 p1, 0x1

    :hosHz_show_end
"""
    i = first_insn(body)
    body = body[:i] + inj + "\n" + body[i:]
    text = text[:a] + body + text[b:]
    open(p, "w", encoding="utf-8").write(text)
    return os.path.relpath(p, dec).split(os.sep)[0], [f"show method {h.split()[-1]}", f"smart={smart}",
                                                      f"speed={speed}", f"switch field={sw_field}"]


# ------------------------------------------------------------------ apk plumbing

def dex_name(smali_dir):
    return "classes.dex" if smali_dir == "smali" else smali_dir.replace("smali_", "") + ".dex"


def rebuild(apktool, work, apk, name, patcher):
    dec = os.path.join(work, "dec_" + name)
    shutil.rmtree(dec, ignore_errors=True)
    run(["java", "-jar", apktool, "d", "-f", "-r", "-o", dec, apk])
    changed_dir, log = patcher(dec)
    built = os.path.join(work, name + "_built.apk")
    run(["java", "-jar", apktool, "b", "-o", built, dec])
    dex = dex_name(changed_dir)
    with zipfile.ZipFile(built) as z:
        new_dex = z.read(dex)
    src = open(apk, "rb").read()
    patched = apk_patch.rebuild_zip(src, replace={dex: new_dex}, add=[])
    zo, zp = zipfile.ZipFile(apk), zipfile.ZipFile(io.BytesIO(patched))
    for i in zo.infolist():
        j = zp.getinfo(i.filename)
        if i.filename != dex and (i.CRC, i.compress_type) != (j.CRC, j.compress_type):
            sys.exit(f"{name}: entry {i.filename} changed")
    if zp.testzip() is not None or len(zo.infolist()) != len(zp.infolist()):
        sys.exit(f"{name}: zip check failed")
    # the injected code must survive a round trip through baksmali
    chk = os.path.join(work, "chk_" + name)
    shutil.rmtree(chk, ignore_errors=True)
    tmp = os.path.join(work, name + "_chk.apk")
    open(tmp, "wb").write(patched)
    run(["java", "-jar", apktool, "d", "-f", "-r", "-o", chk, tmp])
    found = subprocess.run(["grep", "-rl", "HOSHZ\\|hosHzMerged", chk], capture_output=True, text=True).stdout.split()
    if name == "PowerKeeper":
        found = found and subprocess.run(["grep", "-rl", "hosReload", chk], capture_output=True, text=True).stdout.split()
    if not found:
        sys.exit(f"{name}: patch not found after round trip")
    return patched, dex, log


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--powerkeeper", required=True)
    ap.add_argument("--misettings", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--work", default=os.path.join(HERE, "work"))
    a = ap.parse_args()
    work = os.path.abspath(a.work)
    os.makedirs(work, exist_ok=True)
    apktool = os.path.join(work, "apktool.jar")
    if not os.path.exists(apktool):
        run(["curl", "-fsSL", "-o", apktool, APKTOOL_URL])

    def pk(dec):
        ppm = open(smali_file(dec, "Lcom/miui/powerkeeper/utils/PowerKeeperPackageManager;"), encoding="utf-8").read()
        p = smali_file(dec, DFS)
        t, log = patch_powerkeeper_smali(open(p, encoding="utf-8").read())
        open(p, "w", encoding="utf-8").write(t)
        open(p[:-len(".smali")] + "$HosTableObserver.smali", "w", encoding="utf-8").write(HOS_OBSERVER_CLASS)
        return os.path.relpath(p, dec).split(os.sep)[0], log

    os.makedirs(a.out, exist_ok=True)
    info = []
    for name, apk, fn in (("PowerKeeper", a.powerkeeper, pk), ("MiSettings", a.misettings, patch_misettings)):
        apk = os.path.abspath(apk)
        patched, dex, log = rebuild(apktool, work, apk, name, fn)
        open(os.path.join(a.out, name + ".apk"), "wb").write(patched)
        o, p = hashlib.md5(open(apk, "rb").read()).hexdigest(), hashlib.md5(patched).hexdigest()
        info.append(f"{name} orig={o} patched={p} dex={dex} :: " + "; ".join(log))
        print(info[-1])
    open(os.path.join(a.out, "info.txt"), "w").write("\n".join(info) + "\n")


if __name__ == "__main__":
    main()
