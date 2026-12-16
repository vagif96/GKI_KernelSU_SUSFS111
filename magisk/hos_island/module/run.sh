#!/system/bin/sh
# Action button: island lift = Settings.System hos_island_offset (dp), unset = 6 (plugin v2 default)
MODDIR=${0%/*}
[ -f "$MODDIR/common.sh" ] || MODDIR=/data/adb/modules/hos_island
. "$MODDIR/common.sh"
cur=$(settings get system $K 2>/dev/null)
case "$cur" in ''|null) cur=6 ;; esac

P=$(pm path miui.systemui.plugin 2>/dev/null | head -n 1 | sed 's/^package://')
m=$(md5 "$P")
on=0
if [ "$m" = "$NEW" ]; then
  on=1; echo "- Плагин v2 (остров выше + меню питания): работает."
elif [ -f "$MODDIR/crashed" ]; then
  echo "! Плагин v2 отключён: SystemUI с ним падал. Вернул старый."
  echo "! Напиши мне; повторить - переустановить модуль."
elif [ "$1" = "install" ]; then
  echo "- Плагин v2 включится после перезагрузки."
else
  echo "! Плагин v2 сейчас не работает (${m:-?}). Перезагрузи телефон."
  echo "! Не помогло - пришли скрин этого окна."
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

if [ "$1" = "show" ] || [ "$1" = "install" ] || [ $on = 0 ]; then
  echo "- Подъём: $cur dp (0 = как в стоке, 1 dp ~ 0,16 мм)."
  [ $on = 1 ] && last
  [ "$1" = "install" ] || { echo "- Журнал модуля:"; tail -n 6 "$LOG" 2>/dev/null | sed 's/^/  /'; }
  exit 0
fi

case "$cur" in 0) n=2 ;; 2) n=4 ;; 4) n=6 ;; 6) n=8 ;; 8) n=10 ;; 10) n=12 ;; *) n=0 ;; esac
settings put system $K $n
echo "- Подъём был $cur dp, стал $(settings get system $K) dp (0 = как в стоке)."
p=$(pidof com.android.systemui)
if [ -n "$p" ]; then
  echo tuning > "$MODDIR/tuned_pid"
  kill $p
  echo "- SystemUI перезапускается (панель мигнёт)..."
  i=0
  while [ $i -lt 20 ]; do
    sleep 1; i=$((i + 1))
    q=$(pidof com.android.systemui)
    [ -n "$q" ] && [ "$q" != "$p" ] && { echo "$q" > "$MODDIR/tuned_pid"; break; }
  done
  sleep 6
fi
last "$(pidof com.android.systemui)"
echo "- Мало или много: нажми «Действие» ещё раз (0 → 2 → 4 → … → 12 → 0)."
