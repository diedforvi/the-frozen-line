<p align="center">
  <img src="docs/showcase/cover.jpg" width="100%" alt="Замёрзший поезд. Северная магистраль. 500 вагонов, 10 километров пути.">
</p>

<p align="center">
  <strong><a href="https://github.com/BigLeboWski-fronted/the-frozen-line/releases/download/v1.2.0-preview.1/FrozenLine-1.2-Windows-x64.zip">Скачать для Windows x64</a></strong>
  &nbsp; · &nbsp;
  <strong><a href="https://github.com/BigLeboWski-fronted/the-frozen-line/releases/download/v1.2.0-preview.1/FrozenLine-1.2-macOS.zip">Скачать для macOS</a></strong>
  &nbsp; · &nbsp;
  <a href="https://github.com/BigLeboWski-fronted/the-frozen-line/releases/tag/v1.2.0-preview.1">О выпуске 1.2</a>
</p>

<p align="center"><sub>ПРЕДВАРИТЕЛЬНАЯ ВЕРСИЯ &nbsp; / &nbsp; ОДИН ИГРОК &nbsp; / &nbsp; РУССКИЙ ЯЗЫК</sub></p>

У перрона станции «Иней» из сугроба торчит край почтового вагона. За ним в долину уходит вся «Полярная стрела». До кабины машиниста десять километров. В руках у тебя детская лопатка «Лучик».

**Освободи состав изо льда и запусти локомотив.** Начни с дверной ручки. Когда откроешь дверь, загляни под порог. Пока лёд мешает трапу развернуться, в вагон не попасть.

<table>
  <tr>
    <td width="50%"><img src="docs/showcase/ice.png" alt="Первый удар лопаткой по ледяной стене у вагона"><br><strong>01 &nbsp; Первые сколы</strong><br>Точным ударом освободи ручку. Широким скребком удобнее снять лёд вдоль всей двери.</td>
    <td width="50%"><img src="docs/showcase/mail.png" alt="Проход между ячейками и мешками в почтовом вагоне"><br><strong>02 &nbsp; Почтовый вагон</strong><br>Включи свет у входа и осмотри почтовые ячейки. На станции всё ещё ждут одну из посылок.</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/iney/day_track.png" alt="Вокзал станции Иней со стороны железной дороги"><br><strong>03 &nbsp; Встреча на перроне</strong><br>Ищи Веру у красной тележки. Если она уже разобрала почту, зайди в зал ожидания.</td>
    <td width="50%"><img src="docs/screenshots/iney/night_square.png" alt="Окна мастерской во дворе под северным сиянием"><br><strong>04 &nbsp; Мастерская за вокзалом</strong><br>Дойди до верстака Тимура. Помоги ему с приводом семафора и подбери заточку под свой инструмент.</td>
  </tr>
</table>

## От Инея до озера Зеркало

![Схема пути с номерами первых вагонов. Иней, Хвойный бор, Белая долина, Высокий мост, Заречье, Лавинный цирк, Тоннель № 7, Озеро Зеркало.](docs/showcase/route.svg)

Первые партии льда ты носишь к плавильне в рюкзаке. На выручку от продажи воды можно купить скребок, взять сани или увеличить бункер. Чем дальше от перрона, тем больше времени занимает дорога обратно.

У Высокого моста можно поставить ещё одну плавильню, протянуть ленту или поручить расчистку буровому роботу. Пока он работает, загляни в вагон-ресторан. Внутри до сих пор накрыты столы.

## Первая поездка

Распакуй архив и открой **FrozenLine.exe** на Windows или **Замёрзший поезд.app** на Mac. Выбери **«Новая игра»**. Для готовой сборки Godot не нужен.

| Действие | Клавиши | Действие | Клавиши |
|---|---|---|---|
| Движение и бег | <kbd>WASD</kbd> <kbd>Shift</kbd> | Основной и второй удар | <kbd>ЛКМ</kbd> <kbd>ПКМ</kbd> |
| Взаимодействие | <kbd>E</kbd> | Передать груз | <kbd>R</kbd> |
| Рюкзак | <kbd>Tab</kbd> | Магазин | <kbd>B</kbd> |
| Карта и дела станции | <kbd>M</kbd> | Фонарь | <kbd>F</kbd> |
| Техника | <kbd>V</kbd> | Строительство | <kbd>G</kbd> |
| Подсказки | <kbd>H</kbd> | Сохранение | <kbd>F5</kbd> |

[Путеводитель по «Инею» со снимками](INEY.md) &nbsp; · &nbsp; [Сообщить об ошибке](https://github.com/BigLeboWski-fronted/the-frozen-line/issues/new?template=bug.md)

<details>
<summary><strong>Как перенести свою партию между Mac и Windows</strong></summary>

Закрой игру на обоих компьютерах. На новом компьютере сначала сохрани копии уже имеющихся файлов. Из папки старой игры перенеси нужную пару файлов в папку новой.

| Система | Папка сохранений |
|---|---|
| Windows | <code>%APPDATA%&#92;FrozenLine&#92;</code> |
| macOS | <code>~/Library/Application Support/FrozenLine/</code> |

У первого маршрута файлы <code>railway.sav</code> и <code>railway.sav.bak</code>. У следующих в имени есть номер, например <code>railway_002.sav</code>. Оставь исходные файлы на месте, пока не убедишься, что прогресс загрузился. Перенос между системами пока не проверен.

</details>

<details>
<summary><strong>Запуск из исходников и проверка сборки</strong></summary>

Открой <code>project.godot</code> в Godot 4.8, дождись импорта и нажми <kbd>F5</kbd> в редакторе. Стартовая сцена — <a href="main.tscn">main.tscn</a>. Для проверки из корня проекта с Godot в PATH выполни команды по порядку.

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/session_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/station_trip.gd -- zero fast
```

Для экспорта обеих версий на Mac положи официальные шаблоны Godot 4.8 <code>macos.zip</code> и <code>windows_release_x86_64.exe</code> в локальный каталог <code>.cache/templates/</code>. Запусти <code>bash scripts/build.sh local-01</code>. Скрипт создаёт отдельную папку <code>builds/local-01/</code>. Для следующей сборки укажи новое имя.

В версии 1.2 проверены прохождение станции, сохранение и загрузка. Пакеты игровых данных обеих платформ запускались на macOS. Запуск EXE на Windows ещё предстоит проверить. Подпись приложения для Mac локальная. Полная сюжетная линия находится в разработке.

</details>

### Журнал разработки

[Устройство поезда](WORLD_TRAIN.md) · [Физика льда](ICE_PHYSICS.md) · [Баланс](BALANCE.md) · [Полевые испытания](FIELD_TRIP.md) · [Проверки](TESTING.md)
