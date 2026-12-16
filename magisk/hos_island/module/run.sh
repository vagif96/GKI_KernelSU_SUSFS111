#!/system/bin/sh
# Action button: island lift = Settings.System hos_island_offset (dp), unset = 6 (plugin v2 default)
MODDIR=${0%/*}
[ -f "$MODDIR/common.sh" ] || MODDIR=/data/adb/modules/hos_island
. "$MODDIR/common.sh"
cur=$(settings get system $K 2>/dev/null)
case "$cur" in ''|null) cur=6 ;; esac

c=$(md5 "$T")
on=0
if stale; then
  echo "! Плагин в product уже заменён, но Android держит старый файл"
  echo "  до ПОЛНОЙ перезагрузки: кнопка питания → «Перезагрузка» (не мягкая)."
elif [ "$c" = "$NEW" ] && sui_loaded; then
  on=1; echo "- Плагин v2 (остров выше + меню питания): работает."
elif [ "$c" = "$NEW" ]; then
  echo "! Плагин v2 на месте, но SystemUI его ещё не загрузил - перезагрузи телефон."
elif [ -f "$MODDIR/crashed" ]; then
  echo "! SystemUI падал с плагином v2 - вернул старый."
  echo "! Пришли мне Загрузки/hos_island_crash.txt."
else
  echo "! Android видит не плагин v2 (${c:-?}). Переустанови модуль и перезагрузись полностью."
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

if [ "$1" = "show" ] || [ $on = 0 ]; then
  echo "- Подъём: $cur dp (0 = как в стоке, 1 dp ~ 0,16 мм)."
  [ $on = 1 ] && last
  echo "- Журнал модуля:"; tail -n 6 "$LOG" 2>/dev/null | sed 's/^/  /'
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
