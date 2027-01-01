# Разработка «Замёрзшего поезда»

[Станции после 1.5.0](STATIONS.md) · [Субтитры и звук](SOUND.md) · [Сравнение в браузере](docs/stations.html)

[Дело на линии и контрольные заезды](LINE.md) · [Как устроены выезды](story/README.md)

[Расчистка и тестовые маршруты](CLEARING.md) · [Игровое устройство](GAME_DESIGN.md) · [Результаты испытаний](TESTING.md) · [Маршрут до кабины](PASSAGE.md) · [План](PROGRESS.md)

## Запуск

Проект открывается из корня в Godot 4.8 Standard. Основная сцена [main.tscn](main.tscn). Исходный язык GDScript. Игровые ресурсы уже подготовлены, при первом импорте движок создаёт локальный каталог `.godot`. Редакторские плагины и сервер для игры не нужны. В [project.godot](project.godot) выбран Mobile, на Mac используется Metal. Физика работает в Jolt. Окно по умолчанию 1280 × 800. Базовое полотно 1440 × 900 при изменении пропорций расширяется.

Для разработки на Mac подойдёт такой запуск из корня. Откройте отдельную вкладку терминала для тестов. До её закрытия дочерние процессы используют указанный ниже каталог. Последовательные запуски видят один и тот же тестовый профиль. В качестве `GODOT` можно задать свой путь к движку.

```bash
export GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
mkdir -p "$PWD/.cache/lab/home"
export HOME="$PWD/.cache/lab/home"
export CFFIXED_USER_HOME="$HOME"
"$GODOT" --headless --path . --import --audio-driver Dummy
"$GODOT" --path . --windowed --resolution 1280x800
```

Запуск без подмены домашнего каталога открывает обычный профиль игры. Для повторных тестов в скриптах используется `test_mode`. Открытую партию пользователя при сборке, отладке и проверках оставляем в покое.

## Где менять поведение

| Задача | Точка входа |
|---|---|
| Старт, меню и обработка действий | [main.gd](main.gd) создаёт сеанс, связывает маршрут и интерфейс, переключает режимы. Назначения в [settings.gd](core/settings.gd). |
| Участки и выезды к работе | [Линия](core/route_line.gd) хранит границы, вскрытые шкафы, ответственные участки и пропуски. [Связь](story/dispatcher.gd) паркует и возвращает технику. [Журнал бригады](ui/dispatcher.gd) показывает выезд, помощь, исследования и пересмотр. |
| Задачи и прохождение | [Проверка действий](core/line_work.gd), [текст](story/line_text.gd), [полевые приборы](story/line_post.gd), [органы управления](ui/line_samples.gd), [звук](story/line_foley.gd), [заключительная сцена](story/last_reel.gd) |
| Пар и парные сопла | [Кожух](core/steam_hood.gd), [скоба](core/twin_head.gd), [модель](world/twin_rail.gd), [подача](world/industry.gd), [приборы в кабине](ui/gauge.gd) |
| Первая глава и повторы | [Состояние и переходы](core/chapter.gd), [постановка](story/director.gd), [реплики и планы](story/sequence.gd), [радио](story/channel.gd), [журнал](ui/episode.gd). [Руководство по главе](story/README.md). |
| Параметры, покупки и способности | [catalog.gd](core/catalog.gd), [projects.gd](core/projects.gd), [rail_tech.gd](core/rail_tech.gd). Состояние, счёт и выдача покупок в [session.gd](core/session.gd). |
| Камера, инструмент и отклик | [player.gd](core/player.gd), [mining.gd](core/mining.gd), [оптика](core/optics.gd), [руки](hands/README.md), [звук](audio/mixer.gd). |
| Лёд | [ice.gd](ice/ice.gd) и [field.gd](ice/field.gd). Детали геометрии, учёта массы и отложенного обновления в [ICE_PHYSICS.md](ICE_PHYSICS.md). |
| Состав и дальность | [route.gd](world/route.gd) держит подробные секции рядом с игроком, отдельные поля для удалённых машин. [car.gd](train/car.gd) управляет дверью, трапом и светом. [Модули вагонов](WORLD_TRAIN.md). |
| Окружение | [Ландшафт](world/landscape.gd), [снег](world/powder.gd), [примятый наст](world/treads.gd), [шейдер](world/snow.gdshader). [Ракурсы и замеры](SNOW.md). |
| Работа у поездов | [Щитки и лотки](core/power.gd), [служебные окна](core/service_line.gd), [внешние приводы](world/side_post.gd), [наряды](core/work_orders.gd), [особые вагоны](core/rarities.gd). |
| Грузы и транспорт | [unload.gd](core/unload.gd) выбирает адрес. [logistics.gd](core/logistics.gd), [rail_net.gd](core/rail_net.gd), [swarm.gd](core/swarm.gd), [pilot.gd](core/pilot.gd) выполняют работу. [Парк](fleet/README.md) и [оборудование](works/README.md). |
| Посёлок, жители, вещи | [Станция](station/district.gd), [движение](station/motion.gd), [переходы](station/course.gd), [реплики](station/voices.gd), [улики](station/notebook.gd), [обмен](station/consignment.gd). |
| Визуальный слой | [menus.gd](ui/menus.gd) связывает страницы. [ink.gd](ui/ink.gd) задаёт цвета и типографику. [hud.gd](ui/hud.gd) отрисовывает игру, [depot.gd](ui/depot.gd) отвечает за общую навигацию. [Дерево](ui/linebook.gd), [карта прокачки](ui/atlas.gd), [блокнот](ui/station.gd), [разговор](ui/talk.gd). |
| Путь состава | [journey.gd](world/journey.gd) обслуживает только стартовый экран. [departure.gd](world/departure.gd) и [outbound.gd](world/outbound.gd) используются при запуске. Режим после рейса в [quarry.gd](ice/quarry.gd). |

## Важные зависимости

- Номер на табличке на единицу больше индекса. Состав идёт по оси −Z, центр секции находится в `Vector3(0,0,-20*i)`. Вход со стороны +X. Слой 1 занят обстановкой и вагонами, слой 2 льдом. Слой 8 используют объекты взаимодействия. При изменении трапа проверяются и [объём ступеней](train/ramp.gd), и [проход персонажа](core/doorway.gd).
- На большом сколе поле меняется раньше, чем готова новая поверхность вместе с её коллизией. Пока идёт пересборка, метка следующего удара может отсутствовать несколько физических тактов. Для проверки дождаться публикации и заново прочитать препятствие. Принудительно открывать ступени нельзя.
- Окно работает через общий склад и обычный перенос. В рюкзаке, кузове, роботах, лентах и на складе лежит массив шести масс. Плавка переносит килограммы в счётчик переработки по сорту, затем в бак поступает вода. Выручка за эту воду начисляется при продаже. Добавление воды или уже проданной массы к переработанным килограммам при сверке дало бы двойной счёт.
- За реальный удар робота отвечает сигнал `drill_contact`. Положение последнего удара служит визуальным событием. В сохранение попадают положение, цель, груз и режим машины. Привод не должен стирать данные из словаря сеанса при отрисовке.
- Клавиша передачи и её подпись используют общий поиск адресата. После фактической сдачи сигнал `unloading` передаёт место, массу и номер операции продажи предыдущей воды. Виджет денег ссылается на [выписку](core/ledger.gd). Переводить деньги из кода интерфейса нельзя.
- Меню чтения и беседы приостанавливают игровое время, добычу, движение и торговлю. Расчёт движения и экономики идёт через `_physics_process`. Под полноэкранными панелями отключается отрисовка трёхмерного мира. В магазине у модели собственный видовой экран. Анимация движения за главным меню не входит в состояние партии.
- В [блокноте](station/notebook.gd) текст источника записывается один раз. Отдельно хранятся введённые символы, наличие предмета, уровень подсказки для конкретного шага и факт выплаты. Горячая клавиша журнала и карта ведут к одному набору записей. Улика, найденная до принятия дела, остаётся в нём.

## Файлы партии

Корень пользовательских данных имеет имя `FrozenLine`. На Mac это `~/Library/Application Support/FrozenLine/`, в Windows — `%APPDATA%\FrozenLine\`. Назначения и качество изображения лежат в `preferences.cfg`. Основной файл первой партии — `railway.sav`, далее `railway_002.sav` и т. д. Автосохранение выполняется раз в 75 секунд активной игры, если оно включено.

[Диспетчер](core/slots.gd) запоминает состояние открытого слота. При изменении файла из другой копии игры прогресс уходит в отдельный слот. [Сеанс](core/session.gd) пишет временный файл, оставляет предыдущую версию в `.bak`, проверяет сигнатуру FRZN и структуру данных при чтении. Формат версии 2 отделён от номера сборки. Обновление прежних сохранений заполняет новые поля. В частности, уже оплаченная лиса остаётся закрытой сделкой. Начатый ответ на вызов поста остаётся прямым повтором, если в старом файле не было типа реле.

Состояние дела хранится вместе с вагоном и грузами. Назначение клавиш и размер субтитров остаются в настройках. Прежняя громкость речи читается для совместимости. В 1.4.0 формат дела поднят до 2. Загрузчик сохраняет звонок 1.3.0, включая время незаконченной сцены. Уже пройденные этапы, личные отметки, грузы и поездка остаются в силе. Состояние новых участков читается из реального поля льда при его загрузке. При открытии сохранения 1.2.3 этапы, которые нельзя вывести из реальной выемки или питания, доступны на месте. Повтор сцены отмечен отдельно, его завершение не меняет ни награды, ни основное задание.

В 1.5.0 внутри второй версии дела появился словарь `line` формата 1. У старой партии нет этой записи. [Перенос](core/route_line.gd) берёт уже пройденные этапы, заново находит материалы на полностью очищенных вагонах и проверяет частично очищенные места при подгрузке. Ничего не добавляет в кошелёк и не воссоздаёт лёд. Почтовый тракт и подогрев, очередь бригады, остановка машины, место на листе и положение двух сопел принадлежат конкретной партии. Для прежней отправленной партии доступ к свободной игре сохраняется.

При изменении границы меняйте вместе `END`, соответствующую группу `PARTS` и подсказки участка. Нельзя помещать обязательный контакт в защищённую область. Номер для интерфейса равен индексу плюс единица. Для проверки используйте [объезды](tests/line_detours.gd), [реальные лучи](tests/line_posts.gd) и [сквозной проезд](tests/drive_through.gd).

## Повторение проверок

Команды для 1.5.0 и требования к исходным слотам приведены в [описании испытаний](LINE.md). Внешние сценарии исполняются через движок с подключёнными ресурсами выпуска. Нативный запуск приложения проверяется отдельным режимом `native`.

Исходный проект запускается с параметрами ниже из подготовленного тестового профиля. `--fixed-fps` задаёт длительность обрабатываемого кадра. Быстрее или медленнее реального времени выполняется сценарий, зависит от нагрузки компьютера. Для оценки частоты при обычном ходе физики укажите в сценарии запуска `--rate 0`. В [специальном сравнении 1.2.3](PERFORMANCE.md) шаг намеренно одинаковый, а интервалы между кадрами берутся независимо по часам.

```bash
(
set -eu
mkdir -p .cache
HOME="$(mktemp -d "$PWD/.cache/check_game_XXXXXX")"
export HOME
export CFFIXED_USER_HOME="$HOME"
export XDG_DATA_HOME="$HOME/data" XDG_CACHE_HOME="$HOME/cache" XDG_CONFIG_HOME="$HOME/config"
"$GODOT" --headless --path . --audio-driver Dummy --fixed-fps 60 --script res://train/tests/door_ice.gd
"$GODOT" --headless --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/link_run.gd -- look side
"$GODOT" --headless --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/station_trip.gd -- zero wait fast
"$GODOT" --headless --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/station_return.gd -- zero_logic
"$GODOT" --windowed --resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --script res://tests/relay_puzzle.gd
)
```

Короткие проверки записывают кадры и отчёты в `.cache` либо тестовый `user://`. Для второй последовательности в `link_run` заменить `look side` на `mine`. Параметр `side` выбирает работу с внешними механизмами. Подробный протокол в [FIRST_LINE.md](FIRST_LINE.md).

## Станции в рабочей версии

Координаты станций, состав смены и сохраняемые значения находятся в [core/halts.gd](core/halts.gd). [Двор](station/stops/stop.gd) соединяет трёхмерные объекты, наледь и перемещения людей с [ответами приборов](station/stops/tasks.gd) и [разговорами](station/stops/speech.gd). Местные дела и переходы по маршруту независимы. Учитывайте как текущую расчистку, так и загруженные доли объёма. Новый дополнительный ключ в партии должен читаться и при его отсутствии.

На диске может быть закладка [conversation](station/stops/conversation.gd). Она описывает страницу и ответ до следующего нажатия. При загрузке разговора восстанавливаем позу, реплику и варианты ответа. Не вызывайте заново получение посылки или обработчик обмена. При первом открытии зависящих от пути карточек планшета запоминаем условия в `chapter.line.replies`. В старой партии можно восстановить лишь порядок зафиксированных встреч. При повторном просмотре плёнок читаем `chapter.line.posts` до номера выбранной коробки. Поздние ответы не должны появляться в ранних кадрах.

Готовые модели, два стоп-кадра и банки звуков входят в исходники. Пересобирайте их только после изменения соответствующих материалов. Для сборки дворов и кадров нужен графический драйвер. Без номеров в первой команде будут записаны все восемь дворов. Режим `verify` у каждого из трёх звуковых сценариев сравнивает содержимое без записи.

```bash
"$GODOT" --path . --windowed --resolution 800x450 --audio-driver Dummy --script res://tests/pack_halts.gd -- 66 149
"$GODOT" --path . --windowed --resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --script res://tests/pack_portraits.gd -- pack
"$GODOT" --path . --headless --audio-driver Dummy --script res://tests/pack_beds.gd
"$GODOT" --path . --headless --audio-driver Dummy --script res://tests/pack_contacts.gd
"$GODOT" --path . --headless --audio-driver Dummy --script res://tests/field_listen.gd -- bake
```

Для проверок используйте новый тестовый профиль. В каждом примере ниже все этапы одной проверки выполняются с общим `HOME`. Каждая строка вызывает новый процесс игры. В командах без графики можно заменить `--headless` на `--windowed --resolution 1280x720` для записи кадров.

```bash
export HOME="$(mktemp -d "$PWD/.cache/check_stations_XXXXXX")"
export CFFIXED_USER_HOME="$HOME"
run_station_test() {
    local file="$1"
    shift
    "$GODOT" --path . --headless --audio-driver Dummy --fixed-fps 60 --script "res://tests/$file.gd" -- "$@"
}
# Для двери и первого выезда нужна партия после покупки.
run_station_test field_trip 1
run_station_test field_door
run_station_test first_light
run_station_test first_light full
run_station_test halt_land
run_station_test halt_land reopen
for test in wharf_sale halts_run halt_book halt_guidance halt_returns halt_draisine halt_archive halt_conversation halt_neighbours
do
    run_station_test "$test"
    run_station_test "$test" resume
done
run_station_test station_talk
run_station_test iney_conversation write
run_station_test iney_conversation resume
run_station_test iney_conversation bounds
run_station_test iney_conversation close 30
run_station_test iney_conversation resume 130
run_station_test halt_journey drills
run_station_test expedition mixedLocalChapter 9 1.22
run_station_test halt_journey mixedLocalChapter tactics duet forks
run_station_test halt_journey reopen
run_station_test dockets
run_station_test line_retake
run_station_test line_safety
run_station_test halt_interruption leave
run_station_test halt_interruption return
for tactic in regular skip local
do
    run_station_test halt_lake_work_route "$tactic"
    run_station_test halt_lake_work_route "$tactic" reopen
done
for test in halt_windows halt_evidence
do
    for mode in first resume
    do
        "$GODOT" --path . --windowed --resolution 1280x720 --audio-driver Dummy --fixed-fps 60 --script "res://tests/$test.gd" -- "$mode"
    done
done
```

Для совместимости нужны извлечённые в отдельный каталог исходники 1.5.0 с выполненным импортом. В старом проекте запустите [внешний сценарий](tests/halts_legacy.gd) по абсолютному пути с `-- make sample1`, в текущем с `-- read sample1` и `-- again sample1`. Каждый набор получает новое имя. Порядок проверки закладок в середине реплики приведён в [subtitle_return.gd](tests/subtitle_return.gd).

Частота кадров измеряется в реальном времени. Для сравнения звука в сценах используйте синхронную запись с виртуальным драйвером. Нужен запас места под видео. Для звука работы в поле сценарий использует свои часы захвата, поэтому не передавайте ему `--fixed-fps`.

```bash
"$GODOT" --path . --windowed --resolution 1280x800 --audio-driver Dummy --disable-vsync --script res://tests/halt_perf.gd -- view pictures
"$GODOT" --path . --windowed --resolution 1280x800 --audio-driver Dummy --disable-vsync --script res://tests/halt_perf.gd -- drive road
"$GODOT" --path . --windowed --resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --script res://tests/halt_postcards.gd -- postcard high
"$GODOT" --path . --windowed --resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --script res://tests/halt_postcards.gd -- postcard_night high night
"$GODOT" --path . --windowed --resolution 1280x720 --audio-driver Dummy --fixed-fps 60 --script res://tests/caption_fit.gd
"$GODOT" --path . --windowed --resolution 1280x800 --audio-driver Dummy --write-movie "$HOME/takes.avi" --fixed-fps 60 --script res://tests/listening.gd -- takes hood note boxes dial lamp legacy
"$GODOT" --path . --windowed --resolution 1280x800 --audio-driver Dummy --write-movie "$HOME/mix.avi" --fixed-fps 60 --script res://tests/chapter_mix.gd -- synced private
python3 scripts/check_speech.py "$HOME/Library/Application Support/FrozenLine/mix/" --silent
"$GODOT" --path . --headless --audio-driver Dummy --script res://tests/field_listen.gd -- verify
"$GODOT" --path . --headless --audio-driver Dummy --script res://tests/field_listen.gd -- takes
"$GODOT" --path . --headless --audio-driver Dummy --script res://tests/field_listen.gd -- takes plant
"$GODOT" --path . --headless --audio-driver Dummy --script res://tests/field_listen.gd -- takes materials
```

### Отдельная пробная сборка

У локальной сборки после аудита имя `stations-audit-2`. У неё отдельные настройки и маршруты в `FrozenLine-Audit`, идентификатор приложения на Mac — `org.frozenline.polar.audit`. Первый кандидат `stations-audit` и каталоги с префиксом `stations-audit-` используют тот же профиль. При повторной сборке выберите свободное имя. В [отчёте по замечаниям](AUDIT.md) разделены исходная версия, проверка кандидата и незакрытые вопросы.

Команды ниже выполняются из корня проекта на Mac. Для обычной проверки пакета в macOS и чтения данных Windows через Godot нужны локальные шаблоны экспорта и Godot 4.8 Standard. В комплекте проверки запускается внешний сценарий. Он по очереди передаёт движку PCK и EXE. [Приёмка на ПК](docs/windows-acceptance.md) проводится отдельно.

```bash
version=stations-audit-local
python3 scripts/station_preview.py "$version"
python3 scripts/verify_release.py "$version"
python3 scripts/bundle.py games --preview "$version"
for system in mac windows
do
    python3 scripts/qa_package.py "$version" "$system" halts_packaged --rate 60 --isolated start -- audit
    python3 scripts/qa_package.py "$version" "$system" halts_packaged --rate 60 --isolated start --label again -- audit resume
done
```

Для сквозного прогона и [проверки исправлений](scripts/audit_regression.py) ниже создаётся новый профиль. В каталоге `.cache/qa-…` останутся тестовый маршрут и состояния до и после выхода. Для следующей серии задайте другое имя вместо `control01`. Системные параметры и профиль игрока для этих команд не нужны. При отдельных вызовах движка на Mac задавайте дочернему процессу одновременно `HOME` и `CFFIXED_USER_HOME`, проверьте фактический путь `OS.get_user_data_dir()` до записи.

```bash
series=control01
passage_test() {
    python3 scripts/qa_package.py "$version" windows "$1" --isolated "$series" --label "$2" --rate 60 -- "${@:3}"
}
passage_test expedition expedition mixedAuditChapter 9 1.22
passage_test halt_journey town mixedAuditChapter tactics duet forks
passage_test halt_journey reopen reopen
passage_test halt_interruption leave leave
passage_test halt_interruption return return
samples=".cache/qa-$version/windows/$series/home/Library/Application Support/FrozenLine-Audit"
for system in mac windows
do
    for step in p1 stations scenes menus late
    do
        python3 scripts/audit_regression.py "$version" "$system" "$step" "$series" --samples "$samples"
    done
done
```

В `p1` ограничение на размер файла задаётся в одноразовых дочерних процессах. Диск не заполняется. Проверяются точный размер записи, обрыв на половине файла и два места в конце буфера. В `stations` проверяются разгрузка, закладки, метки и увеличенные приборы. В `scenes` проверяются повторный просмотр и статичные кадры. В `menus` берутся три размера окна. В `late` физика идёт с шагом 1/60 с. Для двух маршрутов учитывается время от выхода из кабины до возвращения за руль. Сводки лежат в `.cache/audit_results` и `.cache/audit_short`.

Чтобы проверить отказ записи по реальным часам, выполните `python3 scripts/qa_package.py "$version" mac save_failure --isolated realtime01 --rate 0 --timeout 420 -- auto`. В этом режиме 60 кадров в секунду служат верхней границей. Отказ длится 131 секунду физики, после восстановления записи игра работает ещё 32 секунды.

Для [измерения выхода на Mac](PERFORMANCE.md#закрытие-приложения-на-mac) нужны локальный пакет с ZIP и ведомостью, а также `swiftc`. Каждый вызов распаковывает новую копию в подкаталоге `.cache/audit_exits`. Возьмите свободные имена серий. В каждой паре используется новый профиль при первом запуске и тот же самый при втором. Системный запрос адресован дочернему приложению после проверки процесса, пути и идентификатора. Для замера времени до первой строки FPS включите `--wait-frames`. Отсчёты читаются из псевдотерминала, чтобы избежать задержки буфера. Обычный выход после 180 кадров включает время старта и отрисовки.

```bash
python3 scripts/audit_mac_exit.py "$version" early01
python3 scripts/audit_mac_exit.py "$version" early02
python3 scripts/audit_mac_exit.py "$version" ready01 --system-pairs 2 --frame-pairs 1 --wait-frames
python3 scripts/audit_mac_exit.py "$version" ready02 --system-pairs 1 --frame-pairs 2 --wait-frames --frames-first
python3 scripts/audit_mac_exit.py stations-play prior01 --system-pairs 1 --frame-pairs 1 --wait-frames
```

Для длительных смен нужен [один снимок производственного двора](tests/stress.gd). В этом сравнении взят уже готовый `stress_baseline.sav` от 1.2.3. Ниже приведён способ получить свой снимок. При повторении выбирайте новые имена. Не запускайте другие экземпляры игры в ходе измерений. Для сравнения зафиксируйте размер окна, настройки и хеш входного файла.

```bash
python3 scripts/qa_package.py "$version" mac stress --isolated soak_seed01 --window 1280x720 --rate 0 -- medium_audit 960 only freight
seed=".cache/qa-$version/mac/soak_seed01/home/Library/Application Support/FrozenLine-Audit/stress_medium_audit.sav"
python3 scripts/audit_soak.py "$version" candidate01 "$seed"
python3 scripts/audit_soak_report.py .cache/audit_soak/candidate01
python3 scripts/audit_soak.py stations-play previous01 "$seed" --profile FrozenLine-Stations
python3 scripts/audit_soak_report.py .cache/audit_soak/previous01
mkdir -p .cache/audit_soak/view01
cp docs/measurements/audit/shift.html .cache/audit_soak/view01/
python3 scripts/audit_soak_report.py .cache/audit_soak/candidate01 --compare .cache/audit_soak/previous01 > .cache/audit_soak/view01/cycles.js
```

Файл `shift.html` работает локально. Полные исходные журналы остаются внутри каждого подкаталога `.cache/audit_soak`. В отдельной серии с контрольной точкой `detour_crossing_076.sav` вместо снимка базы используйте `--depart loading`, `--depart ready`, `--depart home` и `--depart drive`. Для каждого режима укажите своё имя каталога. Ключ `--verbose` записывает подробности загрузки.

Если есть ещё один полный прогон предыдущего кандидата, добавьте к команде с `--compare` параметр `--previous .cache/audit_soak/имя_прогона`. На графике появится выбор между кандидатами. Проверяются совпадение исходной партии, оборудования, версии ОС и настроек измерения, все циклы и отсутствие других экземпляров игры. Смена источника питания выносится на график отдельно.

Чтобы сократить время работы базы и посмотреть распределение длинных кадров по секундам титула, запустите `python3 scripts/audit_soak.py "$version" brief01 "$seed" --cycles 16 --work-seconds 2 --trace-render`. Этот запуск включает дополнительные счётчики рендерера, поэтому его нельзя подставить в пару к обычной длительной смене.

Для [реестра с фильтрами](docs/audit.html) источниками служат [таблицы замечаний](AUDIT.md) и протоколы `builds.json`, `checks.json`, `route.json` в `docs/measurements/audit`. Команда `python3 scripts/audit_register.py` обновляет строки и суммы архивов на странице. Параметр `--check` сверяет их без записи. Порядок приоритетов и короткие подписи находятся в [сценарии формирования страницы](scripts/audit_register.py).

Границу рабочей зоны после прохождения состава проверяет [relay_edge](tests/relay_edge.gd). Для этого в серии `stations` берётся копия `route_all_test.sav` из полного заезда. Режимы `place` и `reopen` проверяют новую установку, перемещение и два последовательных сохранения. Для воспроизведения прежнего сбоя положите копию пройденного рейса в тестовый профиль `stations-play` как `edge_source.sav`. Запустите `before` только в нём. Скопируйте семь файлов `edge_*.sav*` в новый изолированный профиль кандидата, запустите `migrate`. Достаточно тестовых файлов. Обычная папка с маршрутами игрока здесь не используется.

Из каталога, содержащего контрольные точки заезда `end_to_end detour`, можно [подготовить прогулку](scripts/station_walk.py) и [позиции для восьми участников](docs/audit-playtest/README.md). Используйте отдельные свободные имена папок, чтобы не потерять историю посещений.

```bash
source_dir=".cache/haltyard/qa_outbound/Library/Application Support/FrozenLine"
python3 scripts/station_walk.py "$source_dir" --build "$version" --out stations-audit-local-walk
python3 scripts/prepare_playtest.py --build "$version" --out stations-local-pilot --source "$source_dir/detour_crossing_412.sav"
```

### Предыдущая сборка станций

На Mac с уже подготовленными шаблонами команда `python3 scripts/station_preview.py stations-play` собирает во временной копии приложения с профилем `FrozenLine-Stations`. На Mac у копии свой идентификатор. В корневом проекте остаётся обычное имя `FrozenLine`. Номер версии в рабочем проекте ещё 1.5.0. Существующая папка сборки не заменяется. Для следующей попытки задайте новое имя с префиксом `stations-`. Скрипт не публикует файлы.

```bash
for system in mac windows
do
    python3 scripts/qa_package.py stations-play "$system" halts_packaged --rate 60 --isolated halts_packaged -- preview
    python3 scripts/qa_package.py stations-play "$system" halts_packaged --rate 60 --isolated halts_packaged --label again -- preview resume
done
```

Для локальной упаковки служит `python3 scripts/bundle.py games --preview stations-play`. В этом режиме имена ZIP и папка назначения зависят от имени сборки. Памятка указывает путь к отдельному профилю. Команда не заменяет готовые архивы и не трогает каталог версии 1.5.0. Скрипт проверяет подпись после распаковки приложения Mac.

При запуске с `native` проверяется сам исполняемый файл. Ключ `--mix` оставляет микшер включённым и проверяет загрузку дорожек меню. Звук выводится в виртуальный драйвер Dummy. Для запуска Windows на Mac нужен Wine. Остальные сценарии подключают содержимое пакета к местному Godot через `--main-pack`. Записи тестового профиля лежат в `.cache/qa-stations-play/<система>/<профиль>/home`. Для продолжения партии сохраните значение `--isolated`, для раздельных отчётов меняйте `--label`.

```bash
python3 scripts/qa_package.py stations-play mac native --window 1280x720 --rate 60 --mix --isolated hot --label title_wide
python3 scripts/qa_package.py stations-play mac title_exit --window 1280x720 --rate 60 --isolated hot --label close
python3 scripts/qa_package.py stations-play windows native --rate 60 --mix --isolated hot --label title
```

### Прогулка по станциям

Для [отдельной прогулки](scripts/station_walk.py) нужны три контрольные точки рейса, в котором местные дела пропущены. С новым тестовым `HOME` внутри `.cache` выполните команды ниже. Функция `run_station_test` определена выше. Для новой папки пробной сборки и прогулки служат параметры `--build` и `--out`.

```bash
run_station_test expedition mixedStationsChapter 9 1.22
run_station_test end_to_end mixedStationsChapter detour forks
python3 scripts/station_walk.py "$HOME/Library/Application Support/FrozenLine"
./builds/stations-walk/Прогулка.command --check
```

[Сценарий подготовки](tests/halt_samples.gd) копирует состояние после 76, 412 и 500 вагонов, пользуется обычным переходом со станции и сохраняет три новых маршрута. Второй процесс открывает их через меню и сверяет состояние. Два следующих запуска проверяют **Продолжить**, метку жителя и запись при закрытии окна в обычном режиме на одноразовых копиях. Проверка сверяет, что изменился только маршрут 03. Ключ `--check` запускает главное меню на 90 кадров с виртуальным звуком. Для игры запустите команду без ключа. Папка `Профиль` находится рядом с ней. Внутри пакетов приложений сохранений нет.

## Сборка

Шаблоны Godot 4.8 Stable для обычной версии движка размещаются локально в `.cache/templates/macos.zip` и `.cache/templates/windows_release_x86_64.exe`. Они исключены из проекта для передачи. Готовые приложения не требуют этих файлов. Сценарий сборки рассчитан на macOS с командными утилитами разработчика, Bash и Python 3. Каталог назначения должен быть свободен.

```bash
bash scripts/build.sh local-check
python3 scripts/verify_release.py local-check
python3 scripts/qa_package.py local-check mac release_check --window 1280x800
python3 scripts/qa_package.py local-check windows session_test
```

[Сборка](scripts/build.sh) импортирует проект, экспортирует два профиля, ставит локальную подпись Mac и проверяет состав обоих пакетов. В [проверке](scripts/verify_release.py) запрещены тестовые папки, рабочие файлы, сохранения и шаблоны экспорта. Пакет данных Windows встроен в EXE, на Mac он лежит в `Contents/Resources/FrozenLine.pck`. Подпись Mac локальная. Нотаризация и коммерческая подпись Windows не выполнялись.

[Внешний раннер](scripts/qa_package.py) оставляет ресурсы игры в экспортированном пакете, сценарии запускает в тестовом движке за его пределами. Режим `native` запускает сам бинарный файл. На Mac для запуска EXE в этом режиме требуется отдельный Wine. У каждого пакета собственный домашний каталог внутри `.cache/qa-<имя>`. Для независимых наборов можно указать `--isolated`. Следующие команды используют один и тот же тестовый профиль по очереди.

```bash
python3 scripts/qa_package.py local-check mac chapter_flow --rate 60 --window 1280x800
python3 scripts/qa_package.py local-check windows chapter_play --rate 60
python3 scripts/qa_package.py local-check windows chapter_play --rate 60 --label sled -- skip look sled glass
python3 scripts/qa_package.py local-check mac chapter_resume --rate 60 --window 1280x800 --isolated with_restart -- sampled rope both
python3 scripts/qa_package.py local-check mac wire_route --rate 60 --window 1920x1080 --isolated vehicle -- sampled
python3 scripts/qa_package.py local-check mac expedition -- mixedChapter 9 1.22
python3 scripts/qa_package.py local-check mac end_to_end -- mixedChapter forks
python3 scripts/qa_package.py local-check mac postgame
python3 scripts/qa_package.py local-check mac relief
```

Вторая команда продолжает после покупки ротора. Она делает отдельные контрольные точки по пути. Четвёртая открывает одну из них для альтернативного маршрута. Результат проверки с ускоренной подачей действий нельзя выдавать за время новичка.

### Сравнение способов расчистки

В отдельном профиле доведите игру до «Луча». Следующие восемь заездов читают один исходный слот, покупают одинаковые модули и пишут результаты в разные каталоги. Запускать по очереди. Испытания до локомотива длительные.

```bash
python3 scripts/qa_package.py local-check mac expedition --isolated lever123 --rate 30 -- mixedStem 7 1.22
for mode in cab echo tools
do
  python3 scripts/qa_package.py local-check mac choice_trip --label "$mode" --isolated lever123 --rate 30 -- "$mode" mixedStem
done
for mode in guide regular long work work_hand
do
  python3 scripts/qa_package.py local-check mac working_route --label "$mode" --isolated lever123 --rate 30 -- "$mode" mixedStem
done
```

[Первая серия](tests/choice_trip.gd) меняет набор инструментов до «Борея». [Вторая](tests/working_route.gd) последовательно добавляет гребёнки, путевые рамы, резонатор и ротор. Последний вариант покупает оба инструмента ещё до комбайна. В соответствующей папке `user://choice_<режим>/` файл `equipment.json` содержит начальные показатели и покупки. При испытании путевых устройств в `sections.json` видны участки и способы завершения. Прогон сравнения 1.2.2 сохранён в [исходных измерениях](docs/measurements/clearing). Для новых заездов установка старой игры не требуется.

Для повторения проверки витрины достаточно чистого профиля. Для проверки кабины нужен `crossing_138.sav` в профиле команд `expedition` и `end_to_end` с параметром `forks` из предыдущего раздела. Для испытания `dispatch_boost` потребуется также контрольная точка № 470.

```bash
python3 scripts/qa_package.py local-check mac tool_stand --isolated stand --window 1920x1080 --rate 60 -- all
python3 scripts/qa_package.py local-check mac drive_cost --window 1280x800 --rate 60
python3 scripts/qa_package.py local-check mac dispatch_boost --rate 60
python3 scripts/clearing.py report
```

[Отчёт о расчистке](scripts/clearing.py) в режиме `report` собирает автономный файл `builds/1.2.3/Расчистка.html` из проверенных снимков и замеров в `docs`. Для этого достаточно исходного архива и Python 3. Режим `collect` нужен только для замены опубликованных измерений и предполагает наличие полного внутреннего набора контрольных заездов двух версий.

### Передача сборки и проверка отчётов

Если каталог сборки назван по версии из `project.godot`, [упаковщик](scripts/bundle.py) подготовит отдельные архивы. Команда `games` помещает в них игру, локальную HTML-памятку и лицензии. Команда `source` отбирает исходники, сценарии и документацию, опуская рабочие профили, служебные папки и собранные приложения. Для воспроизведения напечатанных результатов [проверка первых четырёх вагонов](scripts/line_report.py) и [проверка запуска состава](scripts/release_report.py) читают вложенные в проект записи. Флаг `--refresh` заменяет их новыми после полного запуска соответствующих сценариев.

```bash
python3 scripts/line_report.py
python3 scripts/release_report.py
python3 scripts/bundle.py games
python3 scripts/bundle.py source
python3 scripts/tour.py
```

[Галерея](scripts/tour.py) читает замеры и кадры версии 1.2.2, создаёт рядом с архивами файл «Первые вагоны.html». В браузере он работает с локальными изображениями без подключения к сети. Для смены кадров можно использовать кнопки или клавиши со стрелками.

[Выход со звуком](tests/title_exit.gd) испытывается отдельно. Укажите `--isolated title_probe` без графического окна. В отличие от остальных сценариев, `--rate` здесь ограничивает частоту реальных кадров. Звуковому потоку нужно физическое время для остановки. Для вызова `guide` сначала создайте тестовый слот командой `dockets` в том же профиле.

```bash
python3 scripts/qa_package.py local-check mac title_exit --isolated title_probe --rate 60
python3 scripts/qa_package.py local-check mac dockets
python3 scripts/qa_package.py local-check mac guide --window 1280x800
```

## Материалы

Модели и оформление подготовлены для проекта. Лицензии движка и библиотек перечислены в [уведомлениях](ui/NOTICES.txt). Файлы лицензий шрифтов находятся в [ui/fonts](ui/fonts/). Технические файлы генерации звука, вводные изображения, пользовательские слоты и шаблоны экспорта в приложения и комплект исходников не включаются.
