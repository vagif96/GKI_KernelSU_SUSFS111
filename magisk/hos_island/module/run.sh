#!/system/bin/sh
# Action button: status only; the height is chosen in the module's WebUI menu
MODDIR=${0%/*}
[ -f "$MODDIR/common.sh" ] || MODDIR=/data/adb/modules/hos_island
. "$MODDIR/common.sh"
st=$(sh "$MODDIR/tune.sh" status)
v() { echo "$st" | sed -n "s/^$1=//p"; }
case "$(v plugin)" in
  on) echo "- Плагин v3 (остров выше + меню питания): работает." ;;
  v2) echo "! Стоит старый плагин v2 - установи модуль заново и перезагрузись полностью." ;;
  stale) echo "! Плагин в product уже заменён, но Android держит старый файл"
         echo "  до ПОЛНОЙ перезагрузки: кнопка питания → «Перезагрузка» (не мягкая)." ;;
  notloaded) echo "! Плагин v3 на месте, но SystemUI его ещё не загрузил - перезагрузи телефон." ;;
  crashed) echo "! SystemUI падал с плагином v3 - вернул старый."
           echo "! Пришли мне Загрузки/hos_island_crash.txt." ;;
  *) echo "! Android видит не плагин v3. Переустанови модуль и перезагрузись полностью." ;;
esac
echo "- Остров: подъём $(v island) dp (0 = как в стоке)."
echo "- Значки строки состояния: подъём $(v icons) dp."
if [ "$(v burn)" = 1 ]; then echo "- Минутный сдвиг острова (защита от выгорания): как в стоке."
else echo "- Минутный сдвиг острова (защита от выгорания): выключен, остров стоит на месте."; fi
c=$(v calc); [ -n "$c" ] && echo "- Последний расчёт острова: $c"
echo " "
echo "- Высоту меняй в меню модуля: кнопка WebUI (значок с окном)"
echo "  рядом с «Действием» - там +/- и «Применить», сразу видно."
echo "- Журнал модуля:"; tail -n 5 "$LOG" 2>/dev/null | sed 's/^/  /'
