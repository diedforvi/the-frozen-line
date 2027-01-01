"""Подготовить локальные ZIP двух платформ или снимок исходного проекта."""
import argparse
from base64 import b64encode
from html import escape
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile
import zipfile
from station_preview import preview_identity

ROOT = Path(__file__).resolve().parents[1]
VER = re.search(r'config/version="([^"]+)"', (ROOT/'project.godot').read_text())[1]
OUT = ROOT / 'builds' / VER
BASE = 'FrozenLine-' + VER
STAGE = ROOT / '.cache' / 'pack'
LICENCES = [ROOT / 'ui/NOTICES.txt'] + sorted((ROOT/'ui/fonts').glob('*-LICENSE.txt'))


def image(src,alt):
    data=b64encode((ROOT/'docs/screenshots'/src).read_bytes()).decode('ascii')
    media='jpeg' if src.endswith(('.jpg','.jpeg')) else 'png'
    return f'<img alt="{escape(alt)}" src="data:image/{media};base64,{data}">'


def marked(line):
    line=re.sub(r'\[[^]]+\]\([^)]+\)', '', line)
    return re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', escape(line).replace('`',''))


def manual(preview=False):
    entries=(ROOT/'HOW_TO_PLAY.md').read_text().split('## ')[1:]
    profile, _ = preview_identity(OUT.name)
    version_title='СТАНЦИИ · ПРОБНАЯ СБОРКА' if preview else VER
    sections=[]
    for n,entry in enumerate(entries):
        name,*paragraphs=entry.strip().splitlines()
        body=[]
        bullets=False
        for line in paragraphs:
            if not line.strip() or line.startswith('['):continue
            if preview and line.startswith('Отдельная пробная сборка'):
                line=f'Эта копия использует папку `{profile}`. Для сравнения версий переносите только копии маршрутов.'
            if preview and line.startswith('Данные на Mac'):
                line=line.replace('FrozenLine/', profile+'/').replace('FrozenLine\\', profile+'\\')
            if line.startswith('|'):
                if '---' in line or 'Действие' in line:continue
                label,keys=line.strip('|').split('|')
                body.append('<div class="key"><span>'+marked(label)+'</span><kbd>'+marked(keys)+'</kbd></div>')
            elif re.match(r'^\d+\. ', line):
                if not bullets:body.append('<ol>')
                bullets=True
                body.append('<li>'+marked(line.split('. ',1)[1])+'</li>')
            else:
                if bullets:body.append('</ol>')
                bullets=False
                body.append('<p>'+marked(line.removeprefix('- '))+'</p>')
        if bullets:body.append('</ol>')
        if n==0:
            body.insert(1,'<div class="pair">'+image('chapter/hood.png','Кинокамера на переезде')+image('chapter/trowel.png','Первая встреча у вагона')+'</div>')
            body.append('<div class="pair">'+image('clearing/edge.png','Лёд у шпалы')+image('clearing/mail.png','Первый лоток')+'</div>')
        if n==1:
            body.insert(2,'<div class="pair">'+image('line150/dispatch.jpg','Выезд к бригаде по путевой связи')+image('line150/found110.jpg','Осмотр находки у состава')+'</div>')
            body.append('<div class="pair">'+image('line/lever.png','Скоба у второго вагона')+image('line/kitchen.png','Маховик у третьего вагона')+'</div>')
        if n==2:body.append('<div class="pair">'+image('line/journal_far.png','Блокнот Инея')+image('clearing/sample.png','Пробный удар')+'</div>')
        if n==2 and preview:
            body.append('<div class="pair">'+image('../stations/yards/1.jpg','Сосновая днём')+image('../stations/yards/night-6.jpg','Горная ночью')+'</div>')
        if n==3:body.append('<div class="pair">'+image('line150/steam.jpg','Выбор напора под паровым кожухом')+image('line150/twin.jpg','Парная скоба на стыке двух вагонов')+'</div>')
        sections.append(f'<section id="s{n}"><h2>{escape(name)}</h2>'+''.join(body)+'</section>')
    return """<!doctype html>
<html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Замёрзший поезд · памятка путейца</title>
<style>
*{box-sizing:border-box}html{background:#0d1917;color:#e8eee8;scroll-padding-top:18px}
body{max-width:970px;margin:auto;padding:20px;font:17px/1.6 system-ui,sans-serif}
header{position:relative;overflow:hidden;border-radius:20px;background:#1a2c28}
header img{min-height:290px;max-height:430px;object-fit:cover;object-position:center 45%}
header div{position:absolute;inset:0;display:flex;flex-direction:column;justify-content:flex-end;
padding:clamp(22px,6vw,60px);background:linear-gradient(0deg,#0f211fe8,#101b1920)}
h1,h2{line-height:1.12;letter-spacing:-.03em}h1{font-size:clamp(34px,6vw,65px);margin:14px 0}
h2{font-size:clamp(25px,3vw,34px);margin:0 0 24px}b{color:#ffd19b;letter-spacing:.13em;font-size:13px}
section{margin:20px 0;padding:clamp(18px,5vw,41px);border:1px solid #344d44;border-radius:17px;background:#152823}
nav{display:flex;flex-wrap:wrap;gap:8px;margin:17px 0}a{padding:9px 16px;color:#a1e5c7;text-decoration:none;
border:1px solid #476856;border-radius:9px;font-weight:600}a:hover,a:focus{background:#a1e5c7;color:#13241e}
strong,li::marker{font-weight:680;color:#a1e5c7}li{padding:0 0 12px 6px}ol{padding-left:22px}
img{width:100%;display:block;border-radius:10px;height:auto}.pair{display:grid;grid-template-columns:1fr 1fr;gap:12px}
.key{display:flex;align-items:center;justify-content:space-between;gap:20px;border-top:1px solid #32493f;padding:12px 0}
kbd{font:650 16px system-ui;color:#ffd299;text-align:right}footer{color:#abc2b8;padding:22px 4px 35px}
@media(max-width:670px){.pair{grid-template-columns:1fr}.key{display:grid;gap:2px}kbd{text-align:left}body{padding:10px;font-size:16px}}
@media print{nav{display:none}section{break-inside:avoid}*{background:white!important;color:black!important}header div{position:static}header img{display:none}}
</style><header>"""+image('iney/night_track.png','Станция Иней ночью')+f"""<div><b>ПОЛЯРНАЯ СТРЕЛА &nbsp; / &nbsp; {version_title}</b>
<h1>Замёрзший поезд</h1>Памятка путейца</div></header>
<nav><a href="#s0">Начало</a><a href="#s4">Клавиши</a><a href="#s1">Первые вагоны</a><a href="#s2">Иней и депо</a>
<a href="#s3">Техника и пуск</a><a href="#s5">Сохранения</a></nav>
<p>Распакуйте архив целиком. В Windows запустите FrozenLine.exe, на Mac откройте приложение «Замёрзший поезд». 
Выберите «Новая игра», чтобы начать дело «Провожающие. Свет в окнах» в отдельном сохранении. Ниже указаны стандартные клавиши.</p>
"""+''.join(sections)+"""<footer>Иней · Путь 01 &nbsp; / &nbsp; Основной маршрут из 500 вагонов, свободная игра и ледовый полигон.
Дело Ильи идёт через весь состав. Если потеряли след, нажмите C. Для первого рейса завершите дело, проверьте ворота и освободите все 500 вагонов.</footer></html>"""


def game_zips(preview=False):
    app=OUT/'mac/Замёрзший поезд.app'
    exe=OUT/'windows/FrozenLine.exe'
    with (app/'Contents/Info.plist').open('rb') as f:
        bundle=plistlib.load(f)
        assert bundle['CFBundleShortVersionString']==VER
        if preview and bundle['CFBundleIdentifier']!=preview_identity(OUT.name)[1]:
            raise SystemExit('Ожидалась локальная сборка станций.')
    subprocess.run(['codesign','--verify','--deep','--strict',str(app)],check=True)
    (OUT/'Памятка.html').write_text(manual(preview),encoding='utf-8')
    for platform,game in [('Windows-x64',exe),('macOS',app)]:
        with tempfile.TemporaryDirectory(dir=STAGE) as temp:
            top=Path(temp)/BASE
            top.mkdir()
            shutil.copyfile(OUT/'Памятка.html',top/'Памятка.html')
            notices=top/'Лицензии'
            notices.mkdir()
            for src in LICENCES:shutil.copyfile(src,notices/src.name)
            archive=Path(temp)/(BASE+'-'+platform+'.zip')
            # В обеих версиях ставим стандартный флаг UTF-8 у кириллических
            # имён. Иначе часть распаковщиков читает имя приложения как CP437.
            with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=5) as z:
                if game.is_dir():
                    for file in sorted(game.rglob('*')):
                        assert not file.is_symlink(), file
                        if file.is_file() and file.name!='.DS_Store':
                            z.write(file,BASE+'/'+file.relative_to(game.parent).as_posix())
                else:
                    z.write(game,BASE+'/'+game.name)
                for file in sorted(top.rglob('*')):
                    if file.is_file():z.write(file,file.relative_to(temp).as_posix())
            check_zip(archive)
            with zipfile.ZipFile(archive) as z:
                assert BASE+'/Памятка.html' in z.namelist()
                assert BASE+'/Лицензии/NOTICES.txt' in z.namelist()
            if platform=='macOS':
                restored=Path(temp)/'verify'
                subprocess.run(['ditto','-x','-k',str(archive),str(restored)],check=True)
                unpacked=restored/BASE/game.name
                assert (unpacked/'Contents/MacOS/FrozenLine').stat().st_mode & 0o111
                subprocess.run(['codesign','--verify','--deep','--strict',str(unpacked)],check=True)
            archive.replace(OUT/archive.name)


def check_zip(path):
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None
        for name in z.namelist():
            file=Path(name)
            assert not file.is_absolute() and '..' not in file.parts
            assert not set(file.parts)&{'.cache','.agents','.godot','.git','qa.tmp','.github','__pycache__'}
            assert file.suffix not in ('.dat','.sav','.bak','.tpz','.key','.pfx','.tmp')
        print(path.name,len(z.namelist()),'записей,',path.stat().st_size,'байт')


def source_zip():
    dest=OUT/(BASE+'-Source.zip')
    top=BASE+'-Source/'
    paths=[ROOT/p for p in ['project.godot','main.tscn','main.gd','main.gd.uid','export_presets.cfg','.gitignore']]
    paths.extend(p for p in ROOT.glob('*.md') if p.name!='README.md')
    directories = 'audio core fleet hands ice landmarks train station story tests ui works world scripts docs'.split()
    directories += ['addons/veronika_atmosphere/' + m for m in ('weather', 'carriages', 'station_life')]
    for d in directories:
        for p in (ROOT/d).rglob('*'):
            if not p.is_file() or p.is_symlink():continue
            if set(p.parts)&{'__pycache__','qa.tmp','showcase','.godot','.git','.cache'}:continue
            if p.name in ('.DS_Store','IDEAS.md') or p.suffix in ('.pyc','.sav','.bak','.tmp','.dat','.pdf','.docx','.avi','.mp4'):continue
            paths.append(p)
    with tempfile.TemporaryDirectory(dir=STAGE) as temp:
        path=Path(temp)/dest.name
        with zipfile.ZipFile(path,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=3) as z:
            z.writestr(top+'builds/.gdignore','')
            z.writestr(top+'README.md','# Замёрзший поезд · '+VER+'\n\nОткройте project.godot в Godot 4.8 Standard.\n\n[Как играть](HOW_TO_PLAY.md) · [Реализация и сборка](DEVELOPMENT.md) · [Результаты проверок](TESTING.md) · [Дело Ильи](story/README.md) · [Ближайшие вагоны](FIRST_LINE.md) · [Расчистка](CLEARING.md)\n')
            for p in sorted(set(paths)):
                mode=zipfile.ZIP_STORED if p.suffix in ('.mp4','.mp3','.png') else zipfile.ZIP_DEFLATED
                z.write(p,top+p.relative_to(ROOT).as_posix(),compress_type=mode)
        check_zip(path)
        path.replace(dest)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('kind',choices=['games','source','both'])
    parser.add_argument('--preview', help='Папка локальной сборки станций, только для games')
    args=parser.parse_args()
    if args.preview:
        if args.kind!='games' or not re.fullmatch(r'stations-[a-zA-Z0-9_-]+',args.preview):
            parser.error('Для локальной сборки укажите games --preview stations-имя')
        OUT = ROOT/'builds'/args.preview
        BASE = 'FrozenLine-'+args.preview
        if OUT.is_symlink() or not OUT.is_dir():
            parser.error('Не найдена папка пробной сборки')
        targets = ['Памятка.html',BASE+'-macOS.zip',BASE+'-Windows-x64.zip']
        if any((OUT/item).exists() or (OUT/item).is_symlink() for item in targets):
            parser.error('Комплект уже существует. Выберите другую папку сборки.')
    STAGE.mkdir(exist_ok=True,parents=True)
    OUT.mkdir(exist_ok=True,parents=True)
    if args.kind in ['games','both']:game_zips(bool(args.preview))
    if args.kind in ['source','both']:source_zip()
