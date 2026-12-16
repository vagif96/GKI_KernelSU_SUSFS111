#!/system/bin/sh
# Island lift = Settings.System hos_island_offset (dp). Unset = 6 (plugin v2 default).
K=hos_island_offset
NEW=73409ee2746a291c3662ba9313d6095c
cur=$(settings get system $K 2>/dev/null)
case "$cur" in ''|null) cur=6 ;; esac

P=$(pm path miui.systemui.plugin 2>/dev/null | head -n 1 | sed 's/^package://')
m=$(md5sum "$P" 2>/dev/null | awk '{print $1}')
if [ "$m" = "$NEW" ]; then
  echo "- Плагин с подъёмом острова (v2): установлен."
else
  echo "! Плагин v2 НЕ установлен (сейчас: ${m:-?})."
  echo "! Сначала прошей hos4_plugin_island2_RECOVERY.zip в рекавери."
fi

last() {
  l=""
  [ -n "$1" ] && l=$(logcat -d --pid="$1" -s HosIsland:I 2>/dev/null | grep 'top ' | tail -n 1)
  [ -z "$l" ] && [ -z "$1" ] && l=$(logcat -d -s HosIsland:I 2>/dev/null | grep 'top ' | tail -n 1)
  if [ -n "$l" ]; then
    echo "- Последний расчёт: ${l#*HosIsland: }"
    echo "  (первое число = верх острова в стоке, второе = сейчас)"
  else
    echo "- Расчёта ещё не было: включи музыку или таймер, чтобы появился остров."
  fi
}

if [ "$1" = "show" ]; then
  echo "- Сейчас подъём: $cur dp (0 = как в стоке, 1 dp ~ 0,16 мм)."
  last
  exit 0
fi

case "$cur" in 0) n=2 ;; 2) n=4 ;; 4) n=6 ;; 6) n=8 ;; 8) n=10 ;; 10) n=12 ;; *) n=0 ;; esac
settings put system $K $n
echo "- Подъём был $cur dp, стал $(settings get system $K) dp (0 = как в стоке)."
p=$(pidof com.android.systemui)
if [ -n "$p" ]; then
  kill $p
  echo "- SystemUI перезапускается (панель мигнёт)..."
  i=0
  while [ $i -lt 20 ]; do
    sleep 1; i=$((i + 1))
    q=$(pidof com.android.systemui)
    [ -n "$q" ] && [ "$q" != "$p" ] && break
  done
  sleep 6
fi
last "$(pidof com.android.systemui)"
echo "- Мало или много: нажми «Действие» ещё раз (0 → 2 → 4 → … → 12 → 0)."
