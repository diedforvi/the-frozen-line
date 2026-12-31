<p align="center">
  <img src="docs/showcase/cover.jpg" width="100%" alt="Замёрзший поезд. Северная магистраль. 500 вагонов, 10 километров пути.">
</p>

<p align="center">
  <a href="https://github.com/BigLeboWski-fronted/the-frozen-line/releases/download/v1.2.3/FrozenLine-1.2.3-Windows-x64.zip"><img src="docs/showcase/windows.svg" width="47%" alt="Скачать для Windows x64 · 1.2.3 · ZIP · 127 МБ"></a>
  &nbsp;
  <a href="https://github.com/BigLeboWski-fronted/the-frozen-line/releases/download/v1.2.3/FrozenLine-1.2.3-macOS.zip"><img src="docs/showcase/macos.svg" width="47%" alt="Скачать для macOS · 1.2.3 · ZIP · 144 МБ"></a>
</p>

<p align="center">
  <a href="https://github.com/BigLeboWski-fronted/the-frozen-line/releases/tag/v1.2.3"><strong>Что нового в 1.2.3</strong></a>
  &nbsp; · &nbsp; <a href="HOW_TO_PLAY.md">Памятка игрока</a>
  &nbsp; · &nbsp; <a href="docs/screenshots/main/В-пути.mp4">Поезд в движении</a>
  &nbsp; · &nbsp; <a href="https://github.com/BigLeboWski-fronted/the-frozen-line/issues/new?template=bug.md">Сообщить об ошибке</a>
</p>

**У станции «Иней» подо льдом стоит «Полярная стрела».** Сквозь корку видна жёлтая ручка почтового вагона. У тебя в руках детская лопатка «Лучик». До кабины машиниста десять километров.

Начни с двери. Сдавай лёд в плавильню. На выручку от продажи воды покупай инструменты и технику. Когда освободишь все 500 вагонов, поверни ключ в кабине у озера Зеркало. После отправления можно остаться на линии и закончить свои дела.

## Ещё один вагон

<table>
<tr>
<td width="50%" valign="top"><img src="docs/showcase/threshold-123.png" width="100%" alt="Лопатка у порога и янтарная метка на шпале"><br><br><strong>01&nbsp; У самого порога</strong><br>Трапу мешает лёд у шпалы. Наведи прицел на янтарную метку. Когда она станет мятной, бей по выступу.</td>
<td width="50%" valign="top"><img src="docs/screenshots/clearing/stand.png" width="100%" alt="Пробный удар резонатором Эхо по образцу льда"><br><br><strong>02&nbsp; В депо</strong><br>Попробуй «Эхо» в деле ещё до покупки. На стенде выбери сорт льда и сравни, сколько снимет каждый инструмент за удар.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="docs/screenshots/iney/night_square.png" width="100%" alt="Тёплый свет в окнах мастерской у станции Иней"><br><br><strong>03&nbsp; На станции «Иней»</strong><br>Загляни в мастерскую Тимура. Пока греется плавильня, можно заняться приводом семафора или отнести находку Вере.</td>
<td width="50%" valign="top"><img src="docs/screenshots/clearing/bridge.png" width="100%" alt="Из кабины комбайна видны направляющая на мосту и приборы расчистки"><br><br><strong>04&nbsp; На Высоком мосту</strong><br>Зацепись за рейку и удерживай машину на поворотах. На приборе видно, где ещё остался лёд на крыше и бортах.</td>
</tr>
</table>

## От «Инея» до озера Зеркало

![Восемь участков Северной магистрали с номерами первых вагонов](docs/showcase/route.svg)

На коротком участке можно остаться за рулём. В Белой долине у вагона № 139 попробуй выйти из кабины и запустить путевую раму в обе стороны. Пока она работает, успеешь осмотреть соседние вагоны.

[Первая станция](INEY.md) · [Инструменты и улучшения](UPGRADES.md) · [Доставка льда](LOGISTICS.md) · [Сравнение восьми маршрутов](CLEARING.md)

## Первая поездка

Скачай ZIP для своей системы и распакуй его целиком. В Windows запусти **FrozenLine.exe**, на Mac открой **Замёрзший поезд.app**. Выбери «Новая игра». В архиве есть памятка, которую можно читать без интернета.

| Действие | Клавиши | Действие | Клавиши |
|---|---|---|---|
| Двигаться и бежать | <kbd>WASD</kbd> <kbd>Shift</kbd> | Удар и второй приём | <kbd>ЛКМ</kbd> <kbd>ПКМ</kbd> |
| Взаимодействовать | <kbd>E</kbd> | Сдать груз | <kbd>R</kbd> |
| Рюкзак | <kbd>Tab</kbd> | Открыть или закрыть депо | <kbd>B</kbd> |
| Карта | <kbd>M</kbd> | Журнал нарядов | <kbd>J</kbd> |
| Техника | <kbd>V</kbd> | Строительство | <kbd>G</kbd> |
| Малый ход | <kbd>Пробел</kbd> | Зацепиться за рейку | <kbd>Пробел</kbd> + <kbd>ПКМ</kbd> |
| Подсказки | <kbd>H</kbd> | Сохранить | <kbd>F5</kbd> |

Если счётчик показывает **0/500**, а в почтовом вагоне уже горит свет, всё в порядке. Вход открыт, лоток у двери работает. В счётчик вагон попадёт после полной расчистки.

<details>
<summary><strong>Где лежат сохранения</strong></summary>

| Система | Папка |
|---|---|
| Windows | <code>%APPDATA%&#92;FrozenLine&#92;</code> |
| macOS | <code>~/Library/Application Support/FrozenLine/</code> |

Первый маршрут хранится в <code>railway.sav</code> и <code>railway.sav.bak</code>. У следующих в имени есть номер, например <code>railway_002.sav</code>. Перед переносом закрой игру и сохрани копию обеих папок. Копируй нужную пару файлов вместе. Перенос между системами пока не проверен.

</details>

<details>
<summary><strong>Сборка, проверки и ограничения</strong></summary>

Для готовой игры устанавливать Godot не нужно. Чтобы запустить проект из исходников, открой <code>project.godot</code> в Godot 4.8 Standard, дождись импорта и нажми <kbd>F5</kbd>. Главная сцена находится в <a href="main.tscn">main.tscn</a>.

В 1.2.3 доступен весь путь до отправления поезда. Сюжетная кампания ещё в разработке. Версия для Mac подписана локально. Windows EXE проверен через Wine на Mac. Испытание на компьютере с Windows пока впереди.

[Подготовка проекта и экспорт](DEVELOPMENT.md) · [Устройство игры](GAME_DESIGN.md) · [Физика льда](ICE_PHYSICS.md) · [Результаты испытаний](TESTING.md)

</details>

[Поделиться впечатлениями от игры](https://github.com/BigLeboWski-fronted/the-frozen-line/issues/new?template=gameplay.md)

---

<p align="center"><sub>ЗАМЁРЗШИЙ ПОЕЗД&nbsp;  /&nbsp;  1.2.3&nbsp;  /&nbsp;  ОДИН ИГРОК&nbsp;  /&nbsp;  НА РУССКОМ ЯЗЫКЕ</sub></p>
