# Трекер модов — Xiaomi 17 Pro Max (popsicle)

Две прошивки ведутся **раздельно**. Метка в чате: **[3.0.332]** или **[4.0]**.
Файлы: `rom_src/deliver/3.0.332/` (`hos3_332_*`) и `rom_src/deliver/4.0/` (`hos4_*`).
Статусы: ✅ работает · ⚠️ собрано, ждёт проверки · ⏳ ждёт файлы/действие · ❌ не начато · ➖ не нужно.

---

## 🟦 [3.0.332] — порт от обычного Xiaomi 17 → 17 Pro Max

**Состояние:** на телефоне сейчас НЕ стоит. Есть распакованное дерево в Kitchen,
в него уже вшивались прошлые моды. План: репак → прошивка.
**Способ:** только репак (вшить в разделы), модулей нет.

| # | Мод | Статус | Файл в прошивке | md5 |
|---|-----|--------|-----------------|-----|
| 1 | Settings: иконки (40) + Wi-Fi «Сохранённые сети» + Video toolbox | ✅ (работал на 3.0) | `system_ext/priv-app/Settings/Settings.apk` | `daab3482962221dc4ebdede18aad0694` |
| 2 | Power menu 3 слайдера (recovery/fastboot) | ⚠️ **v18** — фикс чёрного экрана после простоя, ждёт теста | `product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk` | `a0c4e26227959e3b7a8a0bfe3ea30f63` |
| 3 | Звук: EU-анлок громкости наушников/BT | ✅ уже вшит в дерево | `odm/etc/audio_policy_engine_stream_volumes_mi.xml` | `f8ef355ae45dd74e3904a90ffb3d18b2` |
| 4 | AI-обработка изображения (SR / AI HDR / MEMC) | ✅ уже в базе (popsicle.xml + props) | — | — |
| 4a | 4-й пункт «AI улучшение изображения» | ⏳ проверить: 3 или 4 пункта на 3.0.332 | см. 4.0 #2 — тот же механизм (мета Галереи) | — |
| 5 | 60 Гц по приложениям | ➖ в базе работает само; мод-файлы есть, в пакет не брали | — | — |

**Файлы, отданные в чат:**
- `hos3_332_repack_Settings+PowerMenu.zip` — Settings + power menu (**у тебя версия с v17** — плагин замени на v18).
- `hos3_332_powermenu_v18.zip` — плагин v18 + README (как ставить, сброс кэшей, тест).
- `hos3_332_audio_BT_EU_unlock_addon.zip` — ➖ не нужен, файл уже в дереве.

**Что дальше:**
1. В дереве проверить md5: `certutil -hashfile system_ext\priv-app\Settings\Settings.apk MD5`
   и `…\product\app\MIUISystemUIPlugin\MIUISystemUIPlugin.apk MD5` (сравнить с таблицей).
2. Положить плагин v18 (и Settings, если в дереве сток) → репак → прошить.
3. Если без формата data: `adb shell su -c "rm -rf /data/system/package_cache/* /data/dalvik-cache/arm64/product@app@MIUISystemUIPlugin*"` → `adb reboot`.
4. Тест power menu: `adb shell su -c "pkill -f miui.systemui.plugin"` → меню → Recovery/Fastboot.
   Не уходит → прислать `adb logcat -s PowerMenu`.

**Справка по power menu 3.0.332:** в framework нет `IStatusBarService.reboot(int)` (только `reboot(boolean)`),
поэтому recovery/fastboot идут через процесс плагина (UID system, право REBOOT). v18 перед командой
будит процесс (провайдер `miui.systemui.plugin.provider.bugreport` + пустой сигнал `ProfileInstallReceiver`)
и повторяет команду через 0.6 / 1.5 / 2.5 с.

---

## 🟩 [4.0] — порт: база 4.0.7.0 от 18 Pro Max + ядро/модем/вендор 4.0.8.0 от 17 Pro Max

**Состояние:** стоит на телефоне сейчас. Разделы EROFS (только чтение), KernelSU + SUSFS.
**Способ:** основной — репак в Kitchen; для быстрых проверок — KSU-модуль с **поздним** bind в `service.sh`
(ранние bind'ы SUSFS снимает). ⚠️ Мета Галереи читается PMS при загрузке → для Галереи только репак.

**Важно:** после обновления прошивки базовые файлы **сменились** — всё, что собиралось раньше под 4.0,
сделано под старую базу и лежит в `4.0/_obsolete_old_base/`. Надо пересобрать под новую.

Текущие стоковые md5 на телефоне (с экрана):
- Settings `/system_ext/priv-app/Settings/Settings.apk` — `9651679514925727877702a06462e91f4` (новая, ≠ старой `d01f1ca9…`)
- Галерея `/product/priv-app/MIUIGalleryGlobal/MIUIGalleryGlobal.apk` — `9cde398b795e887d9fde300b690f4444` (теперь единый APK, Global)
- `/product/etc/device_features/popsicle.xml` — `56b1a08fea994b521d2f989d2e757f0f`
- `/product/etc/build.prop` — `2a6e3cf80687a060467774bf314a4ce3`

| # | Мод | Статус | Что нужно |
|---|-----|--------|-----------|
| 1 | Settings: иконки (40) + Wi-Fi «Сохранённые сети» | ✅ на старой базе → ⏳ пересобрать | новый `Settings.apk` |
| 2 | AI-обработка: 3 пункта (SR / AI HDR / MEMC) | ✅ на старой базе (3 bool в popsicle.xml + 2 пропа) → ⏳ наложить на новые | новые `popsicle.xml`, `build.prop` |
| 2a | 4-й пункт «AI улучшение изображения» | ✅ форс в Settings показал пункт · ⏳ проверить, реально ли улучшает фото | новый `Settings.apk` и/или `MIUIGalleryGlobal.apk` |
| 3 | Power menu 3 слайдера | ⚠️ трансплант был, не подтверждён; скорее всего тот же баг простоя | `framework.jar` (есть ли `reboot(int)`), стоковый плагин |
| 4 | Батарея (динамическая ёмкость) | ❌ | — |
| 5 | 60 Гц по приложениям (PowerKeeper + MiSettings) | ❌ отложено | — |
| 6 | ViperFX вылетает | ❌ не разбирали | — |

**Справка по 2a:** пункт показывается, если `support_screen_enhance_engine` и `support_AI_display` = true
**и** у Галереи в манифесте есть `com.miui.gallery.SCREEN_AI_MODE = "support"`. Два пути:
форс в Settings (`isAiSupport()` без проверки Галереи — проверено, пункт появляется) или мета в Галерее.

**Жду файлы (adb pull, с ноутбука):**
```
adb pull /system_ext/priv-app/Settings/Settings.apk
adb pull /product/priv-app/MIUIGalleryGlobal/MIUIGalleryGlobal.apk
adb pull /product/etc/device_features/popsicle.xml
adb pull /product/etc/build.prop
adb pull /system/framework/framework.jar
```
Крупные — на Google Drive, мелкие — прямо в чат.
