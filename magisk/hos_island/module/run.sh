#!/system/bin/sh
# Action button: status only; the height is chosen in the module's WebUI menu
MODDIR=${0%/*}
[ -f "$MODDIR/common.sh" ] || MODDIR=/data/adb/modules/hos_island
. "$MODDIR/common.sh"
st=$(sh "$MODDIR/tune.sh" status)
v() { echo "$st" | sed -n "s/^$1=//p"; }
case "$(v plugin)" in
  on) echo "- Плагин v2 (остров выше + меню питания): работает." ;;
  stale) echo "! Плагин в product уже заменён, но Android держит старый файл"
         echo "  до ПОЛНОЙ перезагрузки: кнопка питания → «Перезагрузка» (не мягкая)." ;;
  notloaded) echo "! Плагин v2 на месте, но SystemUI его ещё не загрузил - перезагрузи телефон." ;;
  crashed) echo "! SystemUI падал с плагином v2 - вернул старый."
           echo "! Пришли мне Загрузки/hos_island_crash.txt." ;;
  *) echo "! Android видит не плагин v2. Переустанови модуль и перезагрузись полностью." ;;
esac
echo "- Остров: подъём $(v island) dp (0 = как в стоке)."
echo "- Значки строки состояния: подъём $(v icons) dp."
c=$(v calc); [ -n "$c" ] && echo "- Последний расчёт острова: $c"
echo " "
echo "- Высоту меняй в меню модуля: кнопка WebUI (значок с окном)"
echo "  рядом с «Действием» - там +/- и «Применить», сразу видно."
echo "- Журнал модуля:"; tail -n 5 "$LOG" 2>/dev/null | sed 's/^/  /'
