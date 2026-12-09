# Трекер модов — Xiaomi 17 Pro Max (popsicle)

Две прошивки ведутся **раздельно**. Метка в чате: **[3.0.332]** или **[4.0]**.
Файлы: `rom_src/deliver/3.0.332/` (`hos3_332_*`) и `rom_src/deliver/4.0/` (`hos4_*`).
Статусы: ✅ работает · ⚠️ собрано, ждёт проверки · ⏳ ждёт файлы/действие · ❌ не начато · ➖ не нужно.

---

## 🟦 [3.0.332] — порт от обычного Xiaomi 17 → 17 Pro Max

**Состояние:** на телефоне сейчас НЕ стоит. Есть распакованное дерево в Kitchen,
в него уже вшивались прошлые моды. План: репак → прошивка.
**Способ:** разделы **RW (ext4)** — можно ставить прямо на телефон TWRP-зипом / root-копированием, либо вшить репаком.
Готов `hos3_332_powermenu_v18_TWRP.zip` (ставит v18, чистит package_cache и dalvik-кэш плагина) — ещё не отдан.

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

**Состояние:** стоит на телефоне сейчас. Разделы **EROFS (только чтение)** — менять на телефоне нельзя. KernelSU + SUSFS.
**Подписи меню перезагрузки (требование пользователя, НЕ сокращать):** «Без звука» (не «Тихо»), «Режим восстановления» (не «Recovery») — в ДВЕ строки: «Режим» / «восстановления» по центру; «Полёт», «Fastboot». Касается и 3.0.332 — там в v18 ещё «Тихо»/«Recovery», поправить при возврате.
**Всё в одном (01.12):** KSU `hos4_ALL_KSU.zip` (id `hyperos4_ryu_all`, заменяет 5 отдельных — помечает их на удаление) + репак `hos4_ALL_REPACK.zip`. Части: settings `e0ccb36f`, ai popsicle `aa3b9fa4` + build.prop `42a2c82b`, pk `828f45ab`, mis `107448df`, pm `442d79f2` (v3: «Без звука», «Режим / восстановления» в две строки), audio `f8ef355a`. Каждая часть с md5-проверкой и логом (`/data/adb/modules/hyperos4_ryu_all/boot.log`, `service.log`); отключить часть: `off_<имя>`.
**Актуальные файлы 4.0 (02.12):** `rom_src/deliver/4.0/` —
- `hos4_ALL_RECOVERY.zip` — один zip для рекавери: 49 ссылок в system_ext + PowerKeeper v5 (9a43fff1) + Settings v8 (a7ce7733); md5-проверки, неизвестная версия пропускается, повторно безопасно. Принимает сток/прошлые версии (PK b3c8cdee/828f45ab, Settings 96516795/e0ccb36f). Работает только на RW-прошивке (system_ext ext4).
- `hos4_ALL_REPACK.zip` — все файлы модов под Kitchen (Settings v8, PK v5, тулбокс 2.7.7, плагин 442d79f2, MISettings, popsicle, build.prop, аудио) + `optional/product/media/about_logo.png` + `after_flash/hos4_ALL_RECOVERY.zip` + README (размеры ext4, lpmake, vbmeta без флагов, ссылки).
- `hos4_install_scripts.zip`, `hos4_about_logo_RECOVERY.zip`, `hos4_about_logo_REMOVE_RECOVERY.zip`, `about_logo.png`.
Всё прежнее (отдельные KSU/REPACK, PK v5/Settings v8/тулбокс отдельно, фиксы ссылок) удалено — вошло в ALL.
**Обновление порта (06.12):** вышла новая версия порта 18 Pro Max → 17 Pro Max. План: распаковать в Kitchen → сверить md5 8 целевых файлов со стоком 4.0.7.0 (таблица ниже) → совпавшие моды берём из `hos4_ALL_REPACK.zip` как есть, изменившиеся пересобираем → та же чистка → ext4 product/system_ext с ручными размерами, odm EROFS lz4hc, lpmake → ссылки: список из папок Kitchen, фикс-zip для рекавери сразу после прошивки super → прошивка с сохранением данных (INSTALL_CLEAN_RW, «0»). Проверить, менялось ли ядро (boot/init_boot/vendor_boot): старое ядро KSU на новые модули vendor_dlkm не ставить.
**Порт v2.8 (08.12) — сверка стока с 4.0.7.0 v2.7:** SAME — PowerKeeper, MISettings, плагин меню, звук odm → моды из `hos4_ALL_REPACK.zip` 1:1 (PK v5 9a43fff1, MIS 107448df, плагин 442d79f2, аудио f8ef355a).
CHANGED — Settings `9380569b16594145221a1b31264b0a07` (пересобрать v8: иконки/Wi-Fi, AI, батарея, характеристики, картинка), popsicle.xml `d3fb79c4947384e07d8d577507f55a91` и product build.prop `96e93fbecb677f9c11084a2da3e16423` (заново добавить AI-флаги/пропы, если автор не добавил), тулбокс Helper `d2ed4b7eb0b36f044a489abad5a8e6a2` (новый от автора — берём как есть). Ядро: ждём md5 boot/init_boot/vendor_boot/dtbo.
**v2.8 — готово (08.12):** 4 мода сняты с телефона, md5 = наши (PK 9a43fff1, MIS 107448df, плагин 442d79f2, аудио f8ef355a). popsicle.xml 2.8 + 3 bool AI → `535d757b38a5a3760f0d117f9efc94e7`; build.prop 2.8 (автор сменил `ro.sf.support_privacy_shield` true→false — оставлено) + 2 пропа AI → `fa39e112a38287e68f2ce35ab1e3c1cd`. Оба в `magisk/hos4_tools/v2.8_mods/`. Settings 2.8 (185 137 061 Б) — ждём: коннектор Drive не отдаёт файлы > 10 МБ.
**v2.8 Settings — собран (08.12):** `7bd0237c34c5375ef8b390465d09f662` (185 026 397 Б). Проверено: код и ресурсы Settings 2.8 = старый сток (baksmali classes2/3 без отличий, кроме наших правок; 47 115 ресурсов и 26 144 значения совпадают) → перенос 1:1: classes3 (батарея → класс `DeviceBatteryInfo`, характеристики, картинка, AI-пункт), resources.arsc + 3 xml + 39 иконок из v8 с переименованием `ryu_icon_`→`hos_icon_`, `ryu_hidden_`→`hos_hidden_`. Подпись v1 как у оригинала. Исходники правок: `hos4_tools/settings_patches/`, сборка: `transplant_settings.py`.
**v2.8 сборка (08.12):** все 7 модов в проекте Kitchen (md5 сверены). Чистка: 18 удалено, YouTube и YTMusic автор убрал сам. report: product in4k 5 027 201 024 (1824 ф., 578 папок) → мин. ext4 ≈4883 МиБ; system_ext in4k 1 216 499 712 → мин. ≈1188 МиБ; system.img стал 753 524 736 (было 977 506 304). Размеры: **product 5452595200** (5200 МиБ, ≈317 свободно), **system_ext 1394606080** (1330 МиБ, ≈142) → в super останется ≈212 МиБ при odm ≈3.82 ГБ (проверить после сборки odm). Ссылки 2.8: те же 49 + 10 odm, у файлов-ссылок атрибут System стоит — make_ext4fs Kitchen всё равно пишет их файлами → `hos4_v28_fix_links_RECOVERY.zip` (только ссылки) сразу после прошивки, до первой загрузки; установщик RW с `--reboot-recovery` перезагружает в рекавери.
**v2.8 образы (08.12):** odm (Kitchen, lz4hc 9) 3 818 549 248; product 5 452 595 200 (занято 1 251 467/1 331 200 блоков, свободно ≈311 МиБ); system_ext 1 394 606 080 (303 332/340 480, ≈145 МиБ); остальные исходные. Сумма 13 188 567 040, разметка lpmake → запас в super ≈219 МиБ. Дальше: lpmake → `super_new.img` в images пакета 2.8 (оригинал `super_sparse.img` автора не трогать — откат его же INSTALL_CLEAN.bat).
**v2.8 прошивка (08.12):** super_new.img 12 531 200 268 Б (lpmake exit 0) → images пакета 2.8. У автора есть `UPDATE_DIRTY.bat` (ядро/модем/vbmeta/super без ABL/XBL, данные сохраняются; он же шьёт recovery_a/_b). Наш `UPDATE_DIRTY_RW.bat` (make_update_rw.py): super_new.img, boot/init_boot_ksu при наличии, **recovery НЕ шьётся** (нужен свой рекавери для фикса ссылок), vbmeta без флагов, в конце reboot recovery → links-zip + Wipe Dalvik/ART → система. Запасной `INSTALL_CLEAN_RW.bat` (полная, 1 = формат / 0 = сохранить, тоже в рекавери). Откат — авторские скрипты (super_sparse.img). Ядро: ждём md5.
**v2.8 ядро (08.12):** решение пользователя — патчить НОВЫЙ boot 2.8, а не шить снятый с телефона. Root — форк KernelSU (не оригинал). `hos4_tools/bootimg.py`: `info` покажет версию ядра, где сидит root (в ядре = GKI-режим с SUSFS → меняем ядро в boot 2.8; в init_boot = LKM → патчим init_boot 2.8) и vermagic модулей vendor_boot; `swap --reproduce` сначала собирает из старого стока + ядра телефона точную копию boot телефона, только потом новый boot_ksu.img. Снятый с телефона init_boot в images НЕ класть (это init_boot прошлой версии). Ждём файлы: boot/init_boot/vendor_boot 2.8, boot/init_boot старого пакета, boot_ksu/init_boot_ksu с телефона.
**Мини-обновление автора v3.0 (08.12):** вышло поверх 2.8. Ждём список изменений / сам файл. Сверка модов на телефоне — md5 8 файлов (Settings 7bd0237c на 2.8 / a7ce7733 на 2.7, PK 9a43fff1, Helper d2ed4b7e / 6f0931b3, MIS 107448df, плагин 442d79f2, popsicle 535d757b / aa3b9fa4, build.prop fa39e112 / 42a2c82b, аудио f8ef355a). Если 3.0 трогает boot — патчить boot из 3.0, не из 2.8.
**v3.0 установлен (08.12):** на телефоне уже стояла наша сборка 2.8 (popsicle 535d757b, build.prop fa39e112). Мини-OTA автора (`roos_mini_ota_popsicle`, fastbootd) прошил только system_a + system_ext_a (resize), boot/product/odm не трогал. После: build CP2A.260605.016; system_ext = erofs автора (наши Settings/PK слетели), product ext4, odm erofs. md5: Settings `9380569b` (= сток 2.8 → наш мод 7bd0237c подходит 1:1), PowerKeeper `b3c8cdee` (= сток → PK v5 9a43fff1 подходит), Helper новый `c590a5992fef955aee417ae6ff55dd74` (автора, берём как есть); MIS/плагин/popsicle/build.prop/аудио — наши, на месте. План: system_ext 3.0 из папки мини-OTA → Kitchen → наши Settings + PK → ext4 (make_ext4fs) → fastbootd `flash system_ext_a` → рекавери: фикс ссылок (список заново по 3.0) + Dalvik → система. Место: system 3.0 ≈ как 2.8, запас есть.
**v3.0 report (08.12):** проект Kitchen `ota3.0` (system_ext и system сняты с телефона dd). Из образа: Settings 9380569b, PK b3c8cdee, Helper c590a599 — образ целый, сток = 2.8. system_ext 2678 ф., 490 папок, in4k 1 230 872 576 (сток APK + oat у PowerKeeper + MiSightService). MiSightService вернулся → удалить. Ссылки: те же 49, скрипт фикса побайтно = `hos4_v28_fix_links_RECOVERY.zip` → берём его. Размер ext4 оставляем 1394606080 (1330 МиБ, свободно ≈130 МиБ).
**v3.0 diff 2.8→3.0 (system_ext):** автор добавил init.roos_tr_mbn.rc, etc/roos/libxiaomi_qcril_mbnlock.so, roos_v3.txt; изменил 3 файла selinux (file/property contexts, sepolicy.cil), тулбокс + его permissions xml. Settings/PowerKeeper/SystemUI не тронуты. **Собран system_ext 3.0 ext4:** наши Settings 7bd0237c + PK 9a43fff1, без oat и MiSightService, make_ext4fs exit 0, 1394606080 Б, занято 304 248/340 480 блоков (свободно ≈141.5 МиБ). system_a на телефоне 753 565 696 (2.8: 753 524 736, +40 КБ) → в super хватает (запас ≈219 МиБ). (toybox blockdev принимает только 1 устройство.) Прошивка: fastbootd `flash system_ext_a` → рекавери `hos4_v28_fix_links_RECOVERY.zip` → Dalvik → система.
✅ **v3.0 + наш system_ext прошит (08.12):** Settings 7bd0237c, PK 9a43fff1, /system_ext ext4, ссылки настоящие (libpag.hyperos.so → /system_ext/lib64/…; дата ссылки = -T make_ext4fs 2026-12-02 08:09 UTC — похоже, make_ext4fs из PowerShell сам пишет ссылки; уточнить, что вывел zip: fixed 49 или already ok 49). root на месте. Ждём визуальную проверку: иконки, 4-й пункт AI, батарея/характеристики, список 60 Гц, тулбокс.
**Changelog v3.0 автора ↔ diff:** MBN Lock VoLTE/VoWiFi (EU+Турция, выкл. по умолчанию) = init.roos_tr_mbn.rc + libxiaomi_qcril_mbnlock.so + selinux; Toolbox v3.9.1 = Helper + permissions xml; MiuiSystemUI сток (в diff не менялся); roOS_Installer_v4 + шифрованные .roos (мини-OTA 1.1 ГБ = system + system_ext; файлы — из Temp во время установки или dd с телефона). ⚠️ **Новое: OTA на телефоне через тулбокс (Virtual A/B COW v3, v3.0 → v3.1+).** На нашей RW-сборке не использовать без проверки: delta-OTA не пройдёт сверку изменённых разделов, полная — затрёт моды и переключит слот на _b (наши скрипты шьют _a, root в boot_b не будет). Перед любым обновлением: `getprop ro.boot.slot_suffix`, после — переделать system_ext по той же схеме.
✅ **Ядро 2.8 — закрыто (08.12):** пользователь сам пропатчил boot.img из пакета 2.8 приложением своего root-менеджера (форк KernelSU) и прошил; root работает. bootimg.py не понадобился (остаётся в инструментах).
**v3.0 YouTube 60 Гц (08.12):** визуально всё вернулось (батарея, иконки, 4-й пункт AI, список герцовки). YouTube = 60: pk dump — `setScreenEffect youtube fps=60 cookie=249` при каждом входе; `mCustomApps={youtube, videoplayer, incallui, maps, scanner, mediaviewer =60}` = дефолтный список Xiaomi «выключенных» приложений (таблица PK, видимо, сброшена стоковым PK, пока он работал после мини-OTA); mVideoApps/mVideoIdleApps/mVideoLowerFps — облачные, нашим патчем игнорируются; mIsCustomFpsSwitch=true. SF: 60 на окне YouTube ставит система (uid 1000, requestedFrameRate 60 Exact) + FrameRateOverride uid 10369=60 — следствие PK, не сам YouTube. Шаг: переключатель YouTube вкл (выкл→вкл) + перезагрузка → проверить mCustomApps. Если youtube остаётся в mCustomApps — снимать БД PK (databases/shared_prefs) и править.
**PK v6 — разбор (08.12):** MISettings при переключении: (1) пишет в БД PowerKeeper `content://com.miui.powerkeeper.configure/highRefreshRateTable` (выкл = insert package_name, вкл = delete), (2) `Settings.System custom_mode = "pkg,0|1"` — PK по нему обновляет память (updateCustomDataBase). БД с телефона (highrefreshrate.db): выключены только incallui, scanner, mediaviewer, videoplayer — YouTube и Карты ВКЛ (custom_mode=maps,1). А в памяти PK mCustomApps ещё youtube=60, maps=60 → PK не применяет переключатель до перезапуска. План v6: при каждом custom_mode перечитывать mCustomApps из БД + ryuRefresh; не засевать заводской список Xiaomi «60 Гц». Нужен PowerKeeper.apk (v5 9a43fff1) — пользователь не приложил.
✅ **PowerKeeper v6 собран (08.12)** `95e85998a4cd2c4bfa05e7bae6781854` (поверх v5 9a43fff1, меняется только classes.dex; выравнивание и подпись как у v5). Что нового: (1) PK сам следит за таблицей `highRefreshRateTable` (ContentObserver, регистрация в parseInit сразу после custom_mode) и после каждого изменения перечитывает её в mCustomApps (`hosReload`: очистка + все строки = 60 Гц) → ryuRefresh → переключатель действует сразу, без перезагрузки; то же после каждого parseTopDefineAppFromDb (4 вызова). (2) PK больше не пишет в таблицу сам: убраны все 5 insert + mCustomApps.put (cloud list60 и list60_demophone при первом запуске/после сброса, облачный видео-список, 2 места «пакет установлен/обновлён» — после обновления YouTube из Play он возвращался в 60). Удаление строки при удалении приложения осталось. Всё остальное = v5. Проверка: smali→dex 035, baksmali туда-обратно — изменены только DisplayFrameSetting + новый класс `DisplayFrameSetting$HosTableObserver` (и const-string→/jumbo в одном классе из-за роста таблицы строк). Рекавери: `hos4_PK_v6_RECOVERY.zip` (md5 zip ffb6237d), принимает v5 9a43fff1 / сток b3c8cdee. build.py: `instant_table_sync()` + `HOS_OBSERVER_CLASS`. Строки, что уже есть в БД (incallui, scanner, mediaviewer, videoplayer), остаются выключенными, пока пользователь сам их не включит.
✅ **Проверка RW на 3.0 (08.12):** / erofs, /system_ext ext4, /product ext4, /vendor /odm /mi_ext erofs (mi_ext в /proc/mounts дважды — второе монтирование того же раздела). Тест записи (blockdev --setrw + remount,rw + touch): system_ext и product — RW OK. Совпадает с планом (RW = product + system_ext).
✅ **PK v6 на телефоне — работает (08.12):** пользователь: «проблема с ютуб решена, пока всё нормально». PK v6 95e85998 — текущая версия; в следующие репаки/образы класть v6, а не v5 (в `hos4_ALL_REPACK.zip` пока v5). Откат: `hos4_PK_back_to_v5_RECOVERY.zip`.
✅ **Zip ссылок 3.0 (08.12):** пользователь: «прошилось нормально»; ссылки в system_ext настоящие (проверено раньше на libpag.hyperos.so). Вопрос закрыт.
✅ **Эталонный образ super 3.0 (08.12):** снят с телефона `dd /dev/block/by-name/super` → `super_new.img`, 13 421 772 800 Б (raw), md5 `d84016ba01b6ae641bc085521a6e0a84` (телефон = ПК). Внутри: system 3.0 автора (erofs), system_ext 3.0 автора + Settings 7bd0237c + PowerKeeper v6 95e85998 + настоящие ссылки (ext4 RW), product ext4 RW (наши моды), odm с аудио, vendor/mi_ext. Заменяет образ v2 f52b7a0b и lpmake-образ 2.8. Пакет: `images\super_new.img` + пропатченный boot 2.8 как `images\boot_ksu.img` (или init_boot_ksu.img); прошивки модулей/vbmeta — от 2.8 (3.0 их не меняла). Скачан на C:\platform-tools (диска E: у пользователя нет; adb pull в корень диска не работает).
🔍 **Камера: стиль ORIG (как на 18 Pro Max) — разбор (08.12):** камера `/product/priv-app/MiuiCamera` 6.7.000500.0, md5 `d8d623a6cf33183c066dde387452b52c` (Drive, 200 МБ; mod_device madrid_eea_global). Список стилей строит `s2/m.t()` (classes.dex): если `n9/g.I2()` → 3 пункта: "2" natural = ORIG (cvtype_natural_item_btn), "0" = VIBR, "1" = AUTH; иначе только 0/1. I2 = бит 3 маски из HAL: CameraCharacteristics vendor tag `xiaomi.capabilities.stylizationTypeMask` (n9/f.F0(bit): бит 0 c2, 1 = "1", 2 = "0", 3 = "2"). Выбор уходит в HAL как `com.xiaomi.sessionparams.stylizationType` / `com.xiaomi.camera.stylizationType`. Класса Madrid в камере нет (есть Popsicle/Pudding/Pandora); строки камеры XOR-шифр C9/n.k(key,str), имена классов com.mi.device.* — XOR. Варианты: (1) патч I2 → true в APK (product ext4, zip) — пункт появится, но обработку делает HAL; (2) найти источник маски в vendor/odm (erofs). Жду от пользователя значение маски и где она задана.
🔍 **Камера — данные с телефона (08.12):** `dumpsys media.camera`: `xiaomi.capabilities.stylizationTypeMask = 6` (бит 1 AUTH + бит 2 VIBR, ORIG = бит 3 нет) у камер HAL 0, 2, 3, 5. Тег встречается в `/odm/etc/camera/popsicle/bokehsettings.json` (конфиг!) и в libs (vendor/odm camera.qcom.core.so, com.qti.chi.override.so, odm com.xiaomi.capability.bokeh.adapter.so, libcamxmetadata.so, libchifeature2.so). План: взять bokehsettings.json → маска 6 → 14; odm = erofs → KSU-модуль (подмена файла) для проверки, при успехе — в odm при пересборке. Запасной путь — патч I2 в камере.
🧪 **Камера ORIG — тестовый модуль (08.12):** `hos_cam_orig/` (module/ + build.py) → `hos_cam_orig_KSU.zip` (md5 f2f726b3). bokehsettings.json сток `034b458b0a7b3d59aaafc65dbc54023d` (3 секции: back маска 6, front 0, wide 6) → наш `81b4eb8586912013be1e05b6fd95bb14` (back + wide = 14, front 0 не трогали). post-fs-data: bind поверх /odm/... (только если md5 = сток, контекст копируется с оригинала); service.sh: после загрузки, если bind пропал, — bind ещё раз + перезапуск camera provider. Проверка: dumpsys media.camera → маска 14; в камере 3 стиля. Для репака — этот же json в odm (erofs) при следующей пересборке.
✅ **Камера ORIG работает (08.12):** после `pkill -f camera.provider` и закрытия камеры появился третий стиль ORIG — маску HAL берёт именно из bokehsettings.json, патч APK не нужен. Почему не сразу после загрузки: провайдер камеры прочитал сток-файл раньше/мимо bind (dumpsys после загрузки = 6), а приложение камеры держит старые характеристики, пока его не закрыть. **v2** (`hos_cam_orig_v2_KSU.zip`, md5 b14432a8): post-fs-data — bind + если провайдер уже запущен, перезапуск; service.sh — после загрузки читает `dumpsys media.camera`, если где-то ещё 6 — перезапуск провайдера (ждёт до 40 с, пока не станет 14) + `am force-stop com.android.camera`. Всё пишется в log.txt модуля. Для репака: bokehsettings.json (md5 81b4eb85) в odm/etc/camera/popsicle/ — тогда модуль не нужен.
✅ **Камера ORIG v2 подтверждена (08.12):** после перезагрузки ORIG в камере сразу, без команд и закрытия приложения. Закрыто; в следующий репак — json в odm.
💾 **Бэкап модов 3.0 отдан (08.12), полный:** `hos4_v30_mods_backup_2026-12-08.zip` (213 229 199 Б, md5 5453e6e6; первая версия 2072bf73 без плагина и аудио — заменена). 1_files_for_repack: Settings 7bd0237c, PK v6 95e85998, MISettings 107448df, popsicle 535d757b, build.prop fa39e112, bokehsettings 81b4eb85, плагин меню 442d79f2, аудио f8ef355a (оба сняты с телефона и проверены); 2_install_on_phone: PK v6 / откат v5 recovery, ссылки 3.0, модуль камеры v2, bat прошивки; 3_stock_originals: Settings 9380569b, popsicle d3fb79c4, build.prop 96e93fbe, bokehsettings 034b458b (восстановлен из мода 14→6, md5 сошёлся). Сток PK b3c8cdee, MIS 6861633d, плагина 911dd461, аудио 5828292f — в пакете прошивки. Проверка плагина: miui.systemui.plugin 18.3.2.57.0, sharedUserId system, подпись v1 Xiaomi (v2/v3-блока нет); по MANIFEST.MF изменены classes.dex, classes2.dex, resources.arsc + 10 новых pm_ic_* иконок; оба dex разбираются baksmali (8064 + 6346 классов); подписи «Без звука», «Полёт», «Режим\nвосстановления», «Fastboot». Аудио: XML валиден; music HEADSET/A2DP/все *_CE = кривая 0 дБ (как в рецепте bt_volume), USB_CE = USB, нигде нет точек выше 0 дБ, кривые монотонны. Идея пользователя: при обновлении прошивки он отдаёт этот архив + новый сток → переносим правки.
⏳ **Камера ORIG → вшить в odm (09.12), решение пользователя:** не пересобирать весь super, а только odm: dd `/dev/block/mapper/odm_a` с телефона → Kitchen: распаковать, заменить `etc/camera/popsicle/bokehsettings.json` (81b4eb85 из бэкапа), собрать EROFS lz4hc max (как 02.12) → проверить размер (в super ≈200 МБ запаса) → fastbootd: `fastboot flash odm odm_new.img` (resize, как мини-OTA автора). Откат — исходный odm.img тем же способом. После: md5 файла на телефоне = 81b4eb85 без модуля (лог модуля «already active»), аудио f8ef355a на месте → модуль удалить; эталонный super d84016ba станет устаревшим по odm — хранить odm_new.img рядом или снять super заново.
⚠️ Смена контейнера (06.12): мои собранные файлы и рабочие копии (rom_src/deliver, scratchpad) пропали; в репозитории остались трекер и скрипты (ryu_hz/build.py с force_custom_switch, hyperos_settings_icons). Готовые моды есть у пользователя в `hos4_ALL_REPACK.zip`.
**Правило:** для 4.0 каждый мод отдаём **сразу в двух видах** — KSU-модуль (проверка без репака) и файлы под репак.
**Способ:** основной — репак в Kitchen; для быстрых проверок — KSU-модуль с **поздним** bind в `service.sh`
(ранние bind'ы SUSFS снимает). ⚠️ Мета Галереи читается PMS при загрузке → для Галереи только репак.

**Важно:** после обновления прошивки базовые файлы **сменились** — всё, что собиралось раньше под 4.0,
сделано под старую базу и лежит в `4.0/_obsolete_old_base/`. Надо пересобрать под новую.

Стоковые md5 на телефоне (из `md5.txt`, 01.12):

| Файл | Путь на 4.0 | md5 | У меня |
|---|---|---|---|
| Settings | `/system_ext/priv-app/Settings/Settings.apk` | `965167951492572787702a06462e91f4` | ⏳ жду архив |
| Плагин power menu | `/product/app/MIUISystemUIPlugin/MIUISystemUIPlugin.apk` | `911dd461e675d81d2f7d4f5953585f3e` | ⏳ жду архив |
| SystemUI | `/system_ext/priv-app/MiuiSystemUI/MiuiSystemUI.apk` | `936e91dbeae72f1279b96ef1481a4e3f` | ⏳ жду архив |
| Галерея (активная) | `/data/app/…/com.miui.gallery…/base.apk` — **обновление из магазина** | `d22f5d2a0825f66ee74473e257b8b814` | ✅ есть (+ пропатчена) |
| PowerKeeper | `/system_ext/app/PowerKeeper/PowerKeeper.apk` | `b3c8cdeed7525a45fb7991ce847b756d` | ✅ есть |
| MISettings | `/product/priv-app/MISettings/MISettings.apk` | `6861633d8628a45f492ff35430e84c76` | ✅ есть |
| popsicle.xml | `/product/etc/device_features/popsicle.xml` | `56b1a08fea994b521d2f989d2e757f0f` | ⏳ жду архив |
| build.prop | `/product/etc/build.prop` | `2a6e3cf80687a060467774bf314a4ce3` | ⏳ жду архив |
| framework.jar | `/system/framework/framework.jar` | `d21c307c904b4c8b5b63c3a5852973c2` | ⏳ жду архив |
| services.jar | `/system/framework/services.jar` | `7406127310db3dc9c3e7e6223e490477` | ⏳ жду архив |
| miui-services.jar | `/system_ext/framework/miui-services.jar` | `abd8fb6130eb3bc651faf46032df133f` | ⏳ жду архив |
| Звук (Xiaomi) | `/odm/etc/audio_policy_engine_stream_volumes_mi.xml` | `5828292ff6c33c9976a5fde13e3081da` | ✅ это сток, из которого сделан мод |
| Звук (AOSP) | `/vendor/etc/audio_policy_engine_stream_volumes.xml` | `f45ae32b3f042a6471df23500475b137` | ✅ есть, не трогаем |

⚠️ Галерея сейчас работает из **обновления в /data/app**, а не из системной
`/product/priv-app/MIUIGalleryGlobal/`. Значит правка системной Галереи при репаке ничего не даст,
пока стоит обновление. Для 4-го AI-пункта хватает форса в Settings — Галерею не трогаем.

| # | Мод | Статус | Что нужно / файл |
|---|-----|--------|-----------|
| 1 | Settings: иконки (40) + Wi-Fi «Сохранённые сети» | ⚠️ **собрано на новой базе** `37a02301…`: KSU `hos4_settings_icons_wifi_ai_KSU.zip` + репак `…_REPACK.zip` | ждёт проверки |
| 2 | AI-обработка (SR / AI / AI HDR / MEMC) | ✅ **работает** (01.12) после переустановки `hos4_ai_image_KSU.zip` — первая установка не прошла (модуля не было в /data/adb/modules). Dual DPU-ветка Settings не мешает. Репак: `hos4_ai_image_REPACK.zip` | popsicle `aa3b9fa4…`, build.prop `42a2c82b…` |
| 2a | 4-й пункт «AI улучшение изображения» | ⚠️ форс `isAiSupport()` встроен в новый Settings · проверить, реально ли улучшает фото | — |
| 3 | Power menu 3 слайдера | ⚠️ плагин `442d79f2…`: фикс простоя + отступ 40dp + подписи «Полёт», «Fastboot», «Режим / восстановления» (2 строки, `SliderView.createTextElement` меряет по самой длинной строке × число строк), «Без звука». В `hos4_ALL_KSU.zip` v3; ждёт проверки | — |
| 4 | Батарея (живая ёмкость с износом) | ✅ **работает в Settings v8** (02.12) — в v7 карточка не показывалась на странице «Подробная информация» (ветка без данных от сервера Xiaomi) | — |
| 5 | 60 Гц по приложениям (PowerKeeper + MISettings) | ✅ **v4 работает** (01.12, вкл. YouTube) · причина была: облачный `mVideoApps(60)` в onForegroundChanged → `setScreenEffect(youtube, 60, cookie 248)`. Диагностика: `dumpsys activity service com.miui.powerkeeper/.statemachine.PowerStateMachineService` · KSU `hos4_60hz_KSU.zip` + репак `hos4_60hz_PowerKeeper+MISettings.zip` | PK `828f45ab…`, MIS `107448df…` |
| 6 | Звук: EU-анлок наушников/BT | ⚠️ **KSU-модуль** `hos4_bt_volume_KSU.zip` (ранний bind до audioserver + поздний страховочный) · для репака `hos4_audio_BT_EU_unlock.zip` | `odm/etc/…_mi.xml` → `f8ef355a…` |
| 7 | ViperFX вылетает | ➖ на RW-прошивке (02.12) не вылетает — снято с контроля, вернуться, если повторится | — |
| 8 | Тулбокс автора 2.7 → 2.7.7 | ⚠️ **проверено, готово к репаку** (02.12): тот же пакет и подпись, versionCode 20261149 → 20261156, разрешения те же (33=33, allowlist править не надо), +1 receiver; в папке Helper только APK. Файл `hos4_toolbox_2.7.7_REPACK.zip` | `system_ext\priv-app\Helper\Helper.apk` → `6f0931b3…` |
| 9 | «О телефоне»: полные характеристики + своя картинка | ✅ **Settings v8** `a7ce7733500e35a53d6e683f54cc2db5` (база v7 e0ccb36f, изменён только classes3: `DeviceBasicInfoPresenter.showGridView` всегда берёт встроенный JSON — Процессор SD 8 Elite Gen 5, Батарея (живая), Камера 50+50+50 / фронт 50, Экран 6,9" LTPO AMOLED 120 Гц, Разрешение 2608×1200 / задний 976×596, ОЗУ; `MiuiVersionCard.setLogoBlur`: если есть `/product/media/about_logo.png` — показывает её (с уменьшением до ≤1024 px, ошибки глушатся), иначе логотип порта `main_logo`). Сервер Xiaomi для этой модели характеристик не отдаёт. Рекавери: `hos4_Settings_v8_RECOVERY.zip`, картинка: `hos4_about_logo_RECOVERY.zip` (берёт /sdcard/about_logo.png|jpg|webp; `about_logo_remove` — убрать). ALL_REPACK обновлён. ✅ **Работает (02.12):** батарея, полные характеристики и своя картинка показываются (место картинки — не идеальное, но принято). **Картинка — отдельный доп. мод, в образ НЕ вшивать:** перед снятием super убрать `/product/media/about_logo.png` (REMOVE-zip), после — поставить снова | `system_ext\priv-app\Settings\Settings.apk` |

**RW-репак 4.0 (план, 01.12):** super 12800 МБ, свободно ≈1150 МБ. Оценка ext4: system ≈1080–1155, system_ext ≈1195–1275,
product ≈6160–6300 МБ (сейчас erofs 932 / 779 / 4524). Моды живут только в product и system_ext → system можно оставить EROFS.
Сколько надо удалить: только product — 0.5–0.6 ГБ (0.8 с запасом); product + system_ext — 0.85–1.1 (1.4); все три — 1.05–1.3 (1.7).
- ✂️ **Решено удалить — группа B (Google), −1033 МБ:** Gmail2, Maps, Photos, YTMusic, Meet, Drive, Videos, talkback,
  FamilyLinkParentalControls, GoogleRestore, PersonalSafety, SwitchAccess, pangu facebook-appmanager, facebook-services.
- ✂️ **+ системный YouTube** (`product/app/YouTube`, −156 МБ): ReVanced ставится потом модулем (сам ставит нужный сток в /data). Итого удаляем 1189 МБ.
- 🔒 **Не трогать:** MIUIAICR (на нём в Галерее: копирование текста с фото (`AicrOcrSupport`/`ocr_detect`), AI-поиск,
  вырезание объекта, лица), WebView/Trichrome, Play Store/GMS, камера, Галерея, рабочий стол.
- ✂️ **+ Chrome64 (73), LinkToWindows (82), MiSightServiceGlobal (8).** ИТОГО удаляем **1352 МБ** — список закрыт (02.12).
- ✅ Решение: RW = **product + system_ext** (ext4), system/odm/vendor/mi_ext — erofs. В super останется ≈0.2–0.45 ГБ.
- Папки (от корня проекта Kitchen): product\app\{Gmail2,Maps,Photos,YTMusic,Meet,Drive,Videos,talkback,SwitchAccess,YouTube,Chrome64,MiSightServiceGlobal},
  product\priv-app\{FamilyLinkParentalControls,GoogleRestore,PersonalSafety,LinkToWindows}, product\pangu\system\app\facebook-appmanager,
  product\pangu\system\priv-app\facebook-services. НЕ трогать pangu\system\app\XMNfcNci (NFC).
- Super: 13421772800 Б, группа `qti_dynamic_partitions`, Virtual A/B, слот _a, 9 разделов (system, system_ext, product, vendor, odm,
  mi_ext, system_dlkm, vendor_dlkm, mi_product). Шить только super (+ vbmeta с disable-флагами) — boot не трогаем, KSU остаётся.
  Откат: прошить исходный super.sparse.img.
- ⚠️ **odm (3.7 ГБ) не пересобирать:** Kitchen пережимает erofs своими настройками и odm может вырасти на сотни МБ → съест запас super.
  Оставить исходный `odm.img`, аудио — через модуль `hyperos4_ryu_all` (после прошивки он сам пропустит вшитое и подменяет только аудио).
- 🔍 Ищем ещё место (02.12): приложения удалены (1352 МБ). Для удобного запаса product+system_ext нужно ещё ≈50 МБ, для RW system ≈350 МБ.
  `big.txt` получен. Kitchen при распаковке **удалил odm.img** → снять с телефона: `dd if=/dev/block/mapper/odm_a` (3 891 744 768 Б), md5 сверить.
  Кандидаты №28–35: srec/en-US 46, wallpaper_group 86, ai_wallpaper 17, system_ext MiSightService 10, MiuiPrintSpooler 10 (безопасные, 169);
  roos_cc 75 (ios27/coloros/freestyle — похоже, добавил портер; проверить /proc/*/maps), bootanimation-back.zip 106 (проверить desc.txt;
  лучше заменить пустой анимацией), precust_theme 401 (встроенные темы + оформление заднего экрана). НЕ трогать: sysui_editor_wallpaper_group,
  deskclocklib, gmssystem apex, litert/QNN, Provision/SetupWizard, pipeline_infos. Kitchen: «Cannot get info of this super image» → параметры super вводить вручную.
- ✂️ **Решено (02.12): + wallpaper_group (86) + system_ext MiSightService (10).** ИТОГО **1448 МБ** ≥ 1.4 ГБ → product+system_ext RW с запасом. Остальные кандидаты (28, 30, 32–35) не трогаем.
- ✅ **odm.img снят с телефона (02.12):** 3 891 744 768 Б, md5 `84905c52d08ffb22c0098e707bca335f` (телефон = ПК).
- 🔁 **Пользователь решил (02.12): odm тоже пересобрать (EROFS) с аудио-xml, без модуля.** Исходный odm.img → `E:\Кухня\backup\`. Kitchen: EROFS lz4hc (НЕ lzma/deflate). После сборки сверить размеры: если odm вырос и не влезает — вернуть исходный odm.img, аудио через модуль.
- ❌ **Сборка №1 (02.12 10:59):** Kitchen «Размер образа: Авто» дал product 4 998 004 736 Б → make_ext4fs «out of space» (не хватило). system_ext/odm не собирались. Оценка минимума product ≈4.8 ГиБ (in4k 6131−1438 ≈4693 МиБ + inode 1.6% + GDT). План: сначала собрать только odm → замер → задать размеры product/system_ext вручную (config\*_size.txt / не-Авто).
- ✅ **odm пересобран (02.12):** EROFS lz4hc max, 932 323 блока = 3 818 795 008 Б (на 70 МБ меньше исходного) — аудио вшито, модуль не нужен.
- 📐 **Замер папок:** product in4k 4 908 650 496 (1820 файлов, 576 папок) → мин. ext4 ≈4768.5 МиБ (Авто дал 4766 — не хватило ~2 МиБ);
  system_ext in4k 1 230 938 112 (2675/488) → мин. ≈1201.6 МиБ. Под оба в super: 6 844 170 240 Б (6527 МиБ).
- 🎯 **Размеры:** product **5 368 709 120** (5120 МиБ, свободно внутри ≈346), system_ext **1 415 577 600** (1350 МиБ, ≈146);
  остаток в super ≈47 МиБ. Задаём через `config\product_size.txt` / `config\system_ext_size.txt` + не-Авто «Размер образа».
- ✅ **ext4 собраны вручную** (Kitchen игнорит *_size.txt): `E:\Кухня\bin\Windows\AMD64\make_ext4fs.exe -J -T … -S config\<p>_file_contexts -l <size> -C config\<p>_fs_config -L <p> -a /<p> <p>.img <p>`.
  product: 1 222 108/1 310 720 блоков (свободно 346 МиБ), system_ext: 306 985/345 600 (свободно 151 МиБ). Все 9 образов = 13 361 889 280 Б;
  симуляция разметки lpmake (выравнивание 1 МиБ) → конец 13 365 706 752, запас 53.5 МиБ.
- ⏭ super: lpmake напрямую (VAB, slots 3, metadata 65536, группы qti_dynamic_partitions_a/_b по 13421772800, attrs none, _b пустые) → `super_new.img` (sparse).
- ✅ **super_new.img собран (02.12 12:21)** lpmake exit 0, все 9 разделов с верными размерами («Invalid sparse… header magic» — норма для raw-входа). lpdump.exe в Kitchen нет → разметку проверить на телефоне после прошивки. Шить: `fastboot flash super` + vbmeta с `--disable-verity --disable-verification`; откат — исходный super из пакета порта.
- 🧹 **Прошивка — ЧИСТАЯ (с форматированием), решение пользователя 02.12.** Скрипт `INSTALL_CLEAN_RW.bat` (из `INSTALL_CLEAN.bat` автора порта): super = `images\super_new.img` или `E:\super_new.img`; vbmeta_a/_b с `--disable-verity --disable-verification`; boot/init_boot берутся из `images\boot_ksu.img` / `images\init_boot_ksu.img`, если лежат (снять с телефона dd boot_a/init_boot_a до прошивки), иначе сток без root; остановка без перезагрузки при ошибке. Откат — оригинальный `INSTALL_CLEAN.bat`. После: KSU-менеджер/модули заново, custom_switch для 60 Гц.
- ✅ **RW-прошивка установлена (02.12).** Проблемы и решения:
  1) после INSTALL_CLEAN_RW — цикл в fastboot. Причина: vbmeta с `--disable-verity --disable-verification` этот загрузчик не принимает. Помог `FIX_FASTBOOT_LOOP_POPSICLE.bat` автора (vbmeta/vbmeta_system как есть + set_active a). **Правило: на этом порте vbmeta шить БЕЗ флагов.** Скрипт исправлен.
  2) мастер настройки: белый экран после Wi-Fi — шаг Google «Копирование данных» (удалён GoogleRestore). Обход: режим полёта / без сети.
  3) `com.qti.phone` падал на этапе настройки (до режима полёта) — ждём crash.txt.
  Проверить: mount ext4, `ls /dev/block/mapper` (нет *-verity), KSU, custom_switch, все моды.
- ❗ **Найдено (02.12, crash.txt):** symlink'и в product/system_ext попали в ext4 как ОБЫЧНЫЕ файлы с текстом `!<symlink>…` (cygwin-формат Windows-распаковки; ELF magic 213c7379 = "!<sy").
  Падают: `com.qti.phone` (IMS) — `/system_ext/priv-app/ims/lib/arm64/libSurfaceUtil_jni.so`; SystemUI при видео — `/system_ext/priv-app/MiuiSystemUI/lib/arm64/libMiMainColor.so`.
  Причина: ручной make_ext4fs (Kitchen перед упаковкой, видимо, восстанавливает ссылки; или потерян атрибут System у файлов-ссылок).
  Лечение без перепрошивки (раздел RW): найти все такие файлы на телефоне → заменить настоящими symlink (ln -s + тот же SELinux-контекст). Папки Kitchen тоже битые — перед пересборкой чинить.
  links.txt: 59 шт. — 49 в /system_ext (BluetoothExtension, CameraMind, MiuiAudioMonitor, MiuiPrintSpooler, Entitlement, HyperPhone, MiLiteRTServiceStub(QNN), MiuiSystemUI, PowerInsight, Provision, WfdService, systemhelper, ims), 0 в product, 10 в /odm/bin (заводские аудио-тесты *.sh, EROFS — не трогаем; значит Kitchen сам тоже не восстанавливает ссылки).
  Скрипт `hos4_fix_symlinks.zip` → `fix_symlinks.sh` (remount rw, rm + ln -s + chcon -h со старым контекстом, лог /data/local/tmp/fix_symlinks.log).
  + вариант для рекавери `hos4_fix_symlinks_RECOVERY.zip` (монтирует /dev/block/mapper/system_ext_<slot> как ext4 rw, те же 49 ссылок, лог /tmp и /sdcard/fix_symlinks.log).
  ✅ **Ссылки починены (02.12):** SystemUI больше не падает, видео играет. Осталось проверить com.qti.phone/VoLTE, RW (mount/df), 60 Гц (custom_switch), моды.
  ⚠️ На будущее: при любой пересборке из папок Kitchen на Windows сначала восстановить symlink'и (файлы `!<symlink>`), иначе та же проблема.
- ✅ **PowerKeeper v5 (02.12)** `9a43fff197581c373092a3b0ca06b56e`: `parseCustomModeSwitchFromDb` всегда берёт `{"fucSwitch":"true"}` → пишет Settings.System `custom_mode_switch=true` → MISettings показывает список «Приложения с высокой частотой» без флага и после любого форматирования (popsicle нет в `mCustomFpsDeviceArray`). Изменён только этот метод. Рекавери: `hos4_PowerKeeper_v5_RECOVERY.zip` (принимает v4 828f45ab / сток b3c8cdee). `hos4_ALL_REPACK.zip` обновлён. build.py: `force_custom_switch()`.
- ✅ **RW проверен на телефоне:** `/product` и `/system_ext` = ext4 (dm-2/dm-1), verity нет; свободно product 330 МБ, system_ext 135 МБ.
- ✅ **Итоговый образ super снят с телефона (02.12):** `dd /dev/block/by-name/super` → `super_new.img`, 13 421 772 800 Б (raw), md5 `9dfc14460c7f9c421ef592b3a7605fde` (телефон = ПК). Внутри: починенные ссылки + PowerKeeper v5 + все моды. Класть в `images\super_new.img` пакета, шить `INSTALL_CLEAN_RW.bat` (vbmeta без флагов). Прежний RW `super_sparse.img` (битые ссылки) — удалить; `super_sparse_old.img` — откат. Папки Kitchen устарели — дальнейшие правки начинать с этого образа.
- ✅ **Эталонный образ super v2 (02.12, вечер):** снят с телефона после Settings v8 (картинка «О телефоне» не включена — доп. мод), `super_new.img`, md5 `f52b7a0b01a26575e3e6f368158cd104`. Заменяет образ 9dfc1446. Внутри: RW, ссылки, PowerKeeper v5, Settings v8, тулбокс 2.7.7, все моды.

**Справка по 2a:** пункт показывается, если `support_screen_enhance_engine` и `support_AI_display` = true
**и** у Галереи в манифесте есть `com.miui.gallery.SCREEN_AI_MODE = "support"`. Два пути:
форс в Settings (`isAiSupport()` без проверки Галереи — проверено, пункт появляется) или мета в Галерее.

**Файлы получены 01.12** (Drive `hos4_pull`, md5 сверены). Команды на будущее:
```
adb pull /system_ext/priv-app/Settings/Settings.apk
adb pull /product/priv-app/MIUIGalleryGlobal/MIUIGalleryGlobal.apk
adb pull /product/etc/device_features/popsicle.xml
adb pull /product/etc/build.prop
adb pull /system/framework/framework.jar
```
Крупные — на Google Drive, мелкие — прямо в чат.
