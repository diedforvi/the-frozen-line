"""Собирает автономную галерею из настоящих снимков игры. Запускать из каталога проекта."""
from base64 import b64encode
from html import escape
from pathlib import Path
import json

root = Path(__file__).resolve().parents[1]
output = root / 'builds/1.2.2/Первые вагоны.html'
output.parent.mkdir(exist_ok=True,parents=True)
records = json.loads((root/'docs/measurements/line/summary.json').read_text())
parts = []
groups = [
    ('Начало','У почтового вагона',
     'Если на экране есть клавиша сдачи льда, в этой точке уже можно разгрузиться. После сдачи рядом с рюкзаком остаётся вес принятой партии. Справа от кошелька видна выручка за готовую воду.',
     [('Теперь','line/full'),('Раньше','line/old_full'),('После сдачи','line/drop'),('Два события','line/combined')]),
    ('Трап','Лестница и проход',
     'Ручка снимает запор двери. Лестнице отдельно требуется место под ступенями и у боковых направляющих. На выдвинутом трапе кольцо показывает, куда ударить, если мешает порог или верх прохода.',
     [('У ручки','snow/ramp/01_handle'),('Лёд сбоку','snow/ramp/02_edge'),('Трап свободен','snow/ramp/03_free'),('Порог','line/threshold'),('Над головой','line/above')]),
    ('Рукав','Можно начать с окна',
     'Включите щиток в почтовом вагоне. У № 002 разбейте лёд перед красной скобой и потяните за неё. Сюда уже можно сдавать груз. При обычном входе в вагон подпись у щитка тоже объясняет, куда уходит лёд.',
     [('Подход','line/approach'),('Скоба','line/lever'),('Рукав открыт','line/hatch'),('После щитка','line/link'),('До обновления','line/old_link')]),
    ('Лебёдка','Куда отправить лебёдку',
     'Освободите маховик у третьего вагона. Оставьте приём здесь или переведите его к кухне. Если подключить тепло от кухни к первой плавильне, темп переработки вырастет на четверть, пока работает линия.',
     [('Вагон 003','line/wheel'),('Перевод','line/kitchen'),('Окно 004','line/window'),('Подача тепла','line/heat')]),
    ('Иней','Люди первой станции',
     'От плавильни сверните к часам вокзала. Вера бывает у тележки и за стойкой, а Тимур работает в мастерской за зданием. Начать можно и с поезда. Жители заметят, что вы уже успели сделать.',
     [('Днём','iney/day_track'),('За поворотом','iney/before_corner'),('Вера','notebook/current/invite'),('Тимур','notebook/current/mittens'),('Ночью','iney/night_track')]),
    ('Записи','Две улики и одна проверка',
     'Начните со сравнения клейм. У семафора вам пригодятся две записи. Блокнот работает и в отдалении от станции. Неверный ответ останется на ленте. Показать точное действие можно по отдельной третьей просьбе.',
     [('Ведомость','notebook/current/manifest'),('Блокнот','line/journal_far'),('Ключ','line/sender'),('Ошибка','line/retry'),('Первая подсказка','line/help1')]),
    ('Находки','Решение за владельцем',
     'Найденная фигурка останется у вас до сделки. В разговоре с Верой можно передумать. Закладка «Счёт» в рюкзаке хранит сумму и причину каждой операции. Последние два кадра показывают отдельный контрольный пример расчётов.',
     [('В рюкзаке','line/pocket'),('После сделки','line/account'),('История операций','line/ledger')]),
    ('Депо','Первый выбор в депо',
     'Витрина сравнивает выбранный инструмент с тем, который вы держите. Укажите цель кнопкой «Копить». Клавиша B по умолчанию закрывает депо с любой вкладки. На снимках с открытыми покупками баланс подготовлен специально.',
     [('Витрина','palette/800/shop'),('Без денег','palette/800/locked'),('Цель доступна','palette/800/upgrades'),('Дальше','palette/800/tree_day')]),
    ('Котлы','Мастерская на снегу',
     'Силуэт установки меняется по мере покупок. Элементы теплообменника, бункер и вывод к водовозу видны на модели. Можно развивать приём, нагрев и откачку в разном порядке.',
     [('Жаровня','foundry/01_first_active'),('Печь','foundry/02_oven'),('Котёл','foundry/03_boiler'),('Цех','foundry/05_shop'),('Каскад','foundry/08_cascade')]),
    ('Снег','Один маршрут в двух версиях',
     'У поезда видны наносы, рядом с горячей установкой снег подтаивает. Внизу у двери оставлено место, чтобы не скрывались кромка льда и ступени.',
     [('У поезда','snow/after/train'),('Прежний вид','snow/before/train'),('У котла','snow/after/furnace'),('Котёл раньше','snow/before/furnace'),('Следы','snow/after/packed')])
]

def block(index,section):
    label,title,copy,views=section
    group=f's{index}'
    tabs=[]
    for n,(name,pic) in enumerate(views):
        ident=group+'f'+str(n)
        src=root/'docs/screenshots'/(pic+'.png')
        encoded=b64encode(src.read_bytes()).decode('ascii')
        chosen=' checked' if n==0 else ''
        tabs.append(f'<input type="radio" name="{group}" id="{ident}"{chosen}><label for="{ident}">{escape(name)}</label>'
                    f'<figure><img alt="{escape(title+" · "+name)}" loading="lazy" src="data:image/png;base64,{encoded}"></figure>')
    return f'<section id="{group}"><small>ПУТЬ 01 &nbsp; / &nbsp; {index+1:02d}</small><h2>{escape(title)}</h2><p>{escape(copy)}</p><fieldset><legend>Снимки • {escape(label)}</legend>'+''.join(tabs)+'</fieldset><a href="#top">↑ К оглавлению</a></section>'

def comparison():
    result=[]
    for key,label in [('Mine','Добыча у двери'),('Look','Через сумку и щиток')]:
        old,new=(records[p+key] for p in ('plain','early'))
        a,b=old['end'],new['end']
        distance=f"{a['metres']:.1f} → {b['metres']:.1f}".replace('.',',')
        result.append(f"<tr><th>{label}</th><td>{old['far']} → {new['far']}</td><td>{distance}</td><td>{a['hits']} → {b['hits']}</td></tr>")
    return ''.join(result)

intro="""<!doctype html><html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Замёрзший поезд · первые вагоны</title><style>
*{box-sizing:border-box}html{background:#0b1715;color:#f1f0e9;scroll-padding-top:12px}
body{margin:auto;max-width:1120px;padding:24px;font:17px/1.55 system-ui,sans-serif}
section,header{padding:clamp(16px,4vw,48px);background:#142925;border:1px solid #2e4a42;border-radius:20px;margin:0 0 18px}
header{background:linear-gradient(137deg,#213c31,#132623 80%)}
h1,h2{letter-spacing:-.04em;line-height:1.04;margin:14px 0 18px}
h1{font-size:clamp(40px,7vw,80px)}h2{font-size:clamp(29px,4vw,42px)}
small{font-size:13px;font-weight:700;color:#ffc789;letter-spacing:.13em}
nav,fieldset{display:flex;gap:8px;align-items:center;flex-wrap:wrap}
p{max-width:84ch;color:#d0dfd8;margin:0 0 20px}
a{color:#a1e5c7;text-decoration:none;font-size:15px;font-weight:600}
nav a,label{padding:8px 14px;border:1px solid #436159;border-radius:9px;color:#c9e8d9;font-size:16px;cursor:pointer}
a:hover,a:focus,label:hover,input:checked+label{background:#a1e5c7;color:#0b1715}
input,legend{position:absolute;opacity:0;width:1px;height:1px}
input:focus-visible+label{outline:3px solid #ffc789;outline-offset:2px}
figure{order:10;display:none;width:100%;margin:12px 0 6px}
input:checked+label+figure{display:block}
fieldset{border:0;padding:0;min-width:0;margin:0 0 6px}
img{display:block;width:100%;height:auto;border-radius:10px}
table{width:100%;border-collapse:collapse;font-variant-numeric:tabular-nums;margin:18px 0 14px}
td,th{padding:12px 8px;border-top:1px solid #3b544b;text-align:right}
td:nth-child(2){font-weight:750;color:#a1e5c7}th:first-child{text-align:left}
thead th{font-weight:550;color:#ffc789;font-size:14px}
@media(max-width:620px){body{padding:8px;font-size:15px}table,thead th{font-size:12px}th,td{padding:7px 3px}nav a,label{font-size:14px;padding:6px 9px}td{min-width:46px}}
</style><header id="top"><small>ПОЛЯРНАЯ СТРЕЛА &nbsp; / &nbsp; 1.2.2</small><h1>Первые вагоны</h1>
<p>Выбирайте раздел и переключайте снимки над кадром. Все изображения сняты в игре. До кухни можно идти через двери или раньше освободить приёмные окна. В таблице слева результаты первого пути, справа второго.</p>"""
nav=''.join(f'<a href="#s{i}">{s[0]}</a>' for i,s in enumerate(groups))
table='<table><thead><tr><th>От старта до № 004</th><th>Возвраты</th><th>Путь, м</th><th>Удары</th></tr></thead><tbody>'+comparison()+'</tbody></table>'
intro+=table+'<p>Возвратом здесь считается рейс с грузом к предыдущему вагону. Точки прицеливания заданы сценарием. Цена скребка осталась 280 ₽.</p><nav>'+nav+'</nav></header>'
parts=[block(i,section) for i,section in enumerate(groups)]
output.write_text(intro+''.join(parts)+'</html>',encoding='utf-8')
print(output.name,len(groups),'разделов,',sum(len(s[-1]) for s in groups),'снимков,',output.stat().st_size,'байт')
