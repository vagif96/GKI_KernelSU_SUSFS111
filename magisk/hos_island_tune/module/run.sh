#!/system/bin/sh
# Island lift = Settings.System hos_island_offset (dp). Unset = 4 (plugin default).
K=hos_island_offset
cur=$(settings get system $K 2>/dev/null)
case "$cur" in ''|null) cur=4 ;; esac
case "$1" in
  show) echo "- Сейчас остров поднят на $cur dp (0 = как в стоке)."; exit 0 ;;
esac
case "$cur" in 0) n=2 ;; 2) n=4 ;; 4) n=6 ;; 6) n=8 ;; *) n=0 ;; esac
settings put system $K $n
echo "- Было: $cur dp, стало: $(settings get system $K) dp (0 = как в стоке)."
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
fi
echo "- Готово. Включи что-нибудь с островом (музыка, таймер) и посмотри."
echo "- Мало или много — нажми «Действие» ещё раз."
