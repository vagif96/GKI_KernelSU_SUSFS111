Моды для RW-сборки порта 3.3 (Xiaomi 17 Pro Max, popsicle)

Что внутри
  apply.ps1    скрипт: проверяет файлы проекта, кладёт моды, удаляет лишнее, пишет apply_report.txt
  product, system_ext, odm   файлы модов, разложенные как в прошивке

Моды (те же, что были на 3.0; оригиналы 3.3 совпадают с 3.0 один в один)
  Settings.apk                 иконки, «Сохранённые сети» Wi-Fi, AI улучшение изображения, живая ёмкость батареи
  PowerKeeper.apk (v6)         60/120 Гц по приложениям
  MISettings.apk               список приложений для 60 Гц
  MIUISystemUIPlugin.apk       меню перезагрузки: «Без звука», «Полёт», «Режим / восстановления», «Fastboot»
  popsicle.xml + build.prop    AI-обработка изображения (SR / AI HDR / MEMC)
  bokehsettings.json           третий стиль камеры ORIG
  audio_policy_engine_stream_volumes_mi.xml   громкость Bluetooth и наушников без ограничения

Удаляется: Gmail, Карты, Фото, Meet, Диск, Видео, TalkBack, Switch Access, Chrome, Family Link,
  Google Restore, Personal Safety, Связь с Windows, приложения Facebook, MiSight (2 шт.),
  набор обоев wallpaper_group, папки oat у PowerKeeper и MISettings.

Как запускать
  1. Распаковать этот архив в отдельную папку, например C:\hos33_rw (НЕ в папку проекта).
  2. PowerShell, перейти в папку проекта Kitchen (там, где папки product, system_ext, odm).
  3. powershell -ExecutionPolicy Bypass -File C:\hos33_rw\apply.ps1
  4. Прислать apply_report.txt (появится в папке проекта).

Если хоть один файл в проекте не тот, что ожидается, скрипт ничего не меняет и пишет STOPPED.
Повторный запуск безопасен.
