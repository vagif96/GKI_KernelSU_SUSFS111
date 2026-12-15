#!/system/bin/sh
MODDIR=${0%/*}
[ -f "$MODDIR/common.sh" ] || MODDIR=/data/adb/modules/hos_boost_charge
. "$MODDIR/common.sh"

if [ -f "$MODDIR/disable" ]; then
  echo "- Модуль выключен: ускоренная зарядка не поддерживается."
else
  ensure action
fi
echo "- Ускоренная зарядка ($KEY): $(getk)"

src=""
for f in $NODES; do
  o=0; read -r o 2>/dev/null < "$f"
  [ "$o" = "1" ] && src="$src $(basename "${f%/online}")"
done
st=""; read -r st 2>/dev/null < "$PS"/battery/status
if [ -n "$src" ]; then echo "- Зарядка подключена:$src ($st)"; else echo "- Зарядка не подключена ($st)"; fi

uv=0; ua=0
read -r uv 2>/dev/null < "$PS"/battery/voltage_now
read -r ua 2>/dev/null < "$PS"/battery/current_now
mv=$((uv / 1000)); ma=$((ua / 1000)); [ $ma -lt 0 ] && ma=$((-ma))
mw=$((mv * ma / 1000))
echo "- Батарея: ${mv} мВ, ${ma} мА, ~$((mw / 1000)).$(( (mw % 1000) / 100 )) Вт"

p=$(cat "$PIDF" 2>/dev/null)
if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then echo "- Служба модуля: работает"; else echo "- Служба модуля: не запущена (нужна перезагрузка)"; fi

echo "- Последние события:"
if [ -s "$LOG" ]; then tail -n 15 "$LOG" | sed 's/^/  /'; else echo "  (пока нет)"; fi
