"""Проверка полевых результатов и автономная галерея 1.2.3.
collect читает только изолированные маршруты и снимки QA.
report использует уже собранные, обезличенные данные из docs.
"""
import argparse
import base64
import json
import math
import shutil
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / '.cache'
DOC = ROOT / 'docs'
DATA = DOC / 'measurements/clearing'
PICS = DOC / 'screenshots/clearing'
SHIP = ROOT / 'builds/1.2.3'
BEFORE = CACHE / 'qa-1.2.2/mac'
AFTER = CACHE / 'qa-1.2.3/mac'
STAGE = AFTER / 'screen'
CAB = CACHE / 'cab'
BRANCHES = ['cab', 'echo', 'tools', 'guide', 'regular', 'long', 'work', 'work_hand']
LABELS = {
    'cab': 'Прямо к комбайну',
    'echo': '«Эхо» перед комбайном',
    'tools': 'Оба инструмента до комбайна',
    'guide': 'Комбайн и гребёнки',
    'regular': 'Гребёнки и рамы с «Лучом»',
    'long': '«Эхо» у пульта, без ротора',
    'work': 'Оба инструмента по пути',
    'work_hand': 'Оба заранее, работа на линии',
}


def read(p):
    data = json.loads(p.read_text(encoding='utf-8'))
    assert not data.get('error') and not data.get('errors'), p
    return data


def write(p, data):
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')


def collect_routes():
    total = []
    equipment = None
    for cache, ver, count in [(BEFORE, '1.2.2', 3), (AFTER, '1.2.3', 8)]:
        home = cache/'lever123/home/Library/Application Support/FrozenLine'
        for branch in BRANCHES[:count]:
            path = home / ('choice_' + branch)
            controls = read(path / 'equipment.json')
            result = read(path / 'complete.json')
            cfg = {key: controls[key] for key in ['levels', 'mods', 'payments', 'shared']}
            start = controls['start']
            now = result['now']
            assert start['hits'] == 887 and start['trips'] == 182 and start['tool'] == 7
            assert controls['branch'] == branch and now['trips'] > 190
            assert result['won'] and result['ride'] and sum(result['zones']) == 500
            assert result['loads'] >= 16 and result['max_error'] < .001
            assert math.isclose(sum(result['produced']), now['mined'], abs_tol=.001)
            assert math.isclose(now['money'] + controls['spent'], now['earned'], abs_tol=.001)
            assert len(result['produced']) == len(result['processed']) == 6
            common = controls['common']
            for key, n in [('hits',929), ('trips',193), ('money',1554.24947438), ('mined',191731)]:
                assert abs(common[key] - n) < .001, (branch, key, common[key])
            if equipment is None:
                equipment = cfg
                write(DATA / 'checkpoint.json', {**cfg, 'start': start, 'common': common})
            assert equipment == cfg, (ver, branch, 'Снаряжение')
            add_tools = [t for t in (8,9) if t in controls['tools']]
            assert round(controls['spent']) == 2762267 + sum({8:338000, 9:649000}[t] for t in add_tools)
            car_map = {r[0]:'stop' for r in result['stops']}
            segments = []
            finishers = {}
            if branch in BRANCHES[3:]:
                extra = read(path / 'sections.json')
                assert extra['premiums'] == sum(extra['finished'].values()) == 500
                finishers = extra['finished']
                for s in extra['sections']:
                    assert not s['error'] and s['paid'] == s['to'] + 1 - s['from']
                    for n in range(s['from'], s['to'] + 1):
                        assert n not in car_map
                        car_map[n] = 'comb' if s['type']=='Гребёнка' else 'frame'
                segments = extra['sections']
            assert sorted(car_map) == list(range(1,501)), (ver, branch, len(car_map))
            steps = result['steps']
            vortex = next(r[1] for r in steps if 'Шнекоход' in r[0])
            tags = {m:sum(m==v for v in car_map.values()) for m in ['comb','frame','stop']}
            details = {k:result[k] for k in ['steps','stops','zones','produced','processed','loads','checked_sorts','max_error','won','ride','now']}
            details.update({'tools':controls['tools'], 'segments':segments, 'finishers': finishers, 'spent':controls['spent']})
            write(DATA / (ver+'-'+branch+'.json'), details)
            row = {'v':ver, 'branch':branch, 'title':LABELS[branch], 'time':now['elapsed'],
                   'money':now['money'], 'spent':controls['spent'], 'trips':now['trips'], 'mass':now['mined'],
                   'hits':now['hits'], 'vortex':vortex, 'loads':result['loads'], 'max_error':result['max_error'],
                   'checked':result['checked_sorts'], 'methods':tags,
                   'short':sum(r[0]>vortex and r[3]<=120 for r in result['stops'])}
            total.append(row)
            print(ver, branch, round(row['time'],2), row['loads'], row['short'], tags)
    write(DATA / 'routes.json', total)


def collect_segments():
    pairs=[]
    for base,n,trial in [(76,10,'release'),(138,13,'final'),(175,10,'control')]:
        cases=['stops','fast','gear']
        if base!=175: cases.extend(['7','8','9','both'])
        if base==138: cases.append('reverse')
        for mode in cases:
            tag='p%d_%s_%s'%(base,trial,mode)
            if mode=='both': tag='join76' if base==76 else 'join1'
            if mode=='reverse': tag='join2'
            origin = STAGE/tag/'snaps/cab'/tag if base==76 else CAB/tag
            d=read(origin/'frame.json')
            finish=next(p for p in d['points'] if p['stage']=='09_финиш')
            assert d['kgerr'] < .001 and d['loads'] >= 1
            assert finish['count']==base+n and set(map(int,d['paid']))==set(range(base,base+n))
            assert all(q==1 for q in d['paid'].values())
            pairs.append({'start':base+1, 'end':base+n, 'mode':mode, 'time':finish['time'],
                          'kg':finish['kg'], 'rub':finish['rub'], 'halts':d['halts'], 'frame_kg':d['frame'],
                          'finished':d['fin'],'error_kg':d['kgerr'],'loads':d['loads']})
    write(DATA/'segments.json',pairs)
    for name in ['eyeBridge','eyeTunnel','steerblind','p175teethb','counter','p320teethb','p381teethb','p433teethb','p487teethb','heat320']:
        source=CAB/name
        f=read(source/'frame.json')
        assert f['kgerr']<.001 and f['loads']>=1
        data=read(source/('path.json' if name in ['eyeBridge','eyeTunnel'] else 'comb.json'))
        data.update({'paid':f['paid'],'loads':f['loads'],'error_kg':f['kgerr']})
        assert all(q==1 for q in data['paid'].values())
        write(DATA/(name+'.json'),data)
    for out,origin in [
        ('cab-122', BEFORE/'session/cabtest/snaps/cab/old/results.json'),
        ('cab-123', STAGE/'cab_reading/snaps/cab/beforeAfter/results.json'),
        ('back', STAGE/'backward/snaps/cab/backward/frame.json'),
        ('haul', STAGE/'line_safety/snaps/cab/cutlimits/frame.json'),
        ('dispatch', STAGE/'dispatch_boost/snaps/cab/actual/comparison.json'),
        ('expedition', AFTER/'session/home/Library/Application Support/FrozenLine/route_all_test/complete.json'),
        ('relief', AFTER/'session/relief/snaps/relief_logic/review.json'),
        ('trial-shop', STAGE/'tool_stand/snaps/stand/1920/results.json'),
        ('advice', STAGE/'advisor/snaps/advisor/1280/review.json'),
        ('final', STAGE/'final_view/snaps/final_clean123/review.json'),
        ('first', STAGE/'cash/snaps/pass_new_look_side/review.json'),
    ]:
        data=read(origin)
        write(DATA/(out+'.json'),data)
    for version,src in [(122,BEFORE),(123,AFTER)]:
        scene=read(src/'cargo123/performance/snaps/stress_baseline.json')
        assert len(scene['results'])>=12 and scene['frames']==240
        write(DATA/('performance-%d.json'%version),scene)
    for src,rel in [(BEFORE,'session/cabA'),(AFTER,'screen/cabB'),(AFTER,'screen/cabC'),(BEFORE,'session/cabD')]:
        drive=read(src/rel/'snaps/cab_perf.json')
        row=drive['rows'][1]
        assert abs(row['dist']-332.413818)<.001 and abs(row['kg']-194203.716)<.001
        write(DATA/(rel.split('/')[1]+'.json'),drive)
    a,b=[read(DATA/f'cab-{v}.json')['rows'] for v in [122,123]]
    for x,y in zip(a,b):
        for k in ('metres','secs','kg','money','cleared'):
            assert abs(x[k]-y[k])<.001, (k,x[k],y[k])



def collect_shots():
    before=CACHE/'ice123/evidence/before'
    after=STAGE/'ramp_data/evidence/after'
    mail=AFTER/'street/link_run/snaps/pass_new_look_door'
    old=BEFORE/'session/cabtest/snaps/cab/old'
    drive=STAGE/'cab_reading/snaps/cab/beforeAfter'
    trial=CACHE/'trial123/pictures'
    track=STAGE/'frame_trip/snaps/cab/late'
    guide=STAGE/'comb_drive/snaps/cab/bridge'
    end=STAGE/'final_view/snaps/final_clean123'
    rack=STAGE/'tool_stand/snaps/stand/1920'
    info=STAGE/'advisor/snaps/advisor/1280'
    hands=CACHE/'hands123/final'
    shots={
        'before': before/'02-ramp', 'edge':after/'02-ramp', 'aim':after/'03-aim',
        'deployed':after/'04-open', 'threshold':after/'05-right','above':after/'07-top',
        'side':after/'09-side','roof':after/'12-roof','wheel':after/'16-wheel',
        'night':CACHE/'ice123/evidence/night/03-aim',
        'mail':mail/'18_lights', 'mail-load':mail/'22_restored',
        'before-cab':old/'run_в_пути','quick':drive/'run_в_пути','slow':drive/'gear_в_пути',
        'halt':drive/'stop_работа','clear':drive/'stop_готово',
        'trial':trial/'01_map','departure':trial/'02_departure','crop':trial/'03_cut','flowers':trial/'04_greenhouse',
        'levers':track/'04_второй','work':track/'05_проход','map':track/'05_карта',
        'bridge':guide/'02_рейка_182','rails':guide/'03_карта','junction':CAB/'eyeBridge/003',
        'dark':CAB/'eyeTunnel/000', 'missed':CAB/'eyeTunnel/007','turn':CAB/'eyeTunnel/011','retrieved':CAB/'eyeTunnel/012',
        'launch':end/'500','start':end/'key','train':end/'departure_06','result':end/'victory',
        'stats':CAB/'book_actual_1280/01_сводка','guide':CAB/'book_actual_1280/02_линия',
        'sample':rack/'03_скребок','stand':rack/'06_проба_8','shovel':rack/'04_лопатка',
        'advice':info/'after_советы','speed':info/'fast_советы',
        'echo':hands/'02_pulse','roofwork':hands/'05_cast',
    }
    PICS.mkdir(parents=True,exist_ok=True)
    for name,p in shots.items():
        src=p.with_suffix('.png')
        with src.open('rb') as f:
            w,h=struct.unpack('>II',f.read(24)[16:])
            assert w>=1200 and h>=700, (name,w,h)
        shutil.copyfile(src,PICS/(name+'.png'))
    print('Снимков',len(shots))


def seconds(t):
    total=round(t)
    return '%d:%02d:%02d'%(total//3600,(total//60)%60,total%60)


def offline():
    SHIP.mkdir(parents=True,exist_ok=True)
    page=(ROOT/'scripts/clearing.html').read_text(encoding='utf-8')
    data={}
    for name in ['routes','segments','eyeBridge','eyeTunnel','dispatch','cab-123']:
        data[name]=json.loads((DATA/(name+'.json')).read_text(encoding='utf-8'))
    route=read(DATA/'1.2.3-work.json')
    data['lines']=route['segments']
    assert len(data['routes'])==11 and len(data['lines'])==15
    page=page.replace('__MEASURES__', json.dumps(data,ensure_ascii=False,separators=(',',':')))
    import re
    def encoded(match):
        buf=(PICS/(match[1]+'.png')).read_bytes()
        return 'data:image/png;base64,'+base64.b64encode(buf).decode()
    page=re.sub(r'picture:([a-z0-9-]+)',encoded,page)
    assert 'picture:' not in page and '__MEASURES__' not in page
    target=SHIP/'Расчистка.html'
    target.write_text(page,encoding='utf-8')
    print(target.name, target.stat().st_size)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('stage', choices=['collect','report','both'],nargs='?',default='report')
    stage=parser.parse_args().stage
    if stage in ['collect','both']:
        collect_routes()
        collect_segments()
        collect_shots()
    if stage in ['report','both']:offline()
