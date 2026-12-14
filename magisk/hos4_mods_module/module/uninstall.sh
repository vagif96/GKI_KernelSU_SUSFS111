#!/system/bin/sh
# module removed: stock files come back; drop caches built from our files
rm -rf /data/system/package_cache/*
for p in system_ext@priv-app@Settings@ system_ext@app@PowerKeeper@ product@priv-app@MISettings@ product@app@MIUISystemUIPlugin@; do
  rm -f /data/dalvik-cache/arm64/${p}* 2>/dev/null
done
