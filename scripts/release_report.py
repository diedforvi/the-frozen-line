"""Проверка двух прохождений пакета 1.2.2. Опция --refresh берёт новые замеры из своего профиля."""
from argparse import ArgumentParser
import json
from pathlib import Path
import math

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'docs/measurements/passage'
SESSION=ROOT/'.cache/qa-1.2.2/mac/session'
PROFILE=SESSION/'home/Library/Application Support/FrozenLine'


def logs(*scenarios):
    lines=[]
    for scenario in scenarios:
        text=(SESSION/scenario/'log.txt').read_text(encoding='utf-8')
        assert 'ERROR:' not in text and 'SCRIPT ERROR' not in text
        lines.append('── '+scenario+' ──\n'+text)
    return '\n'.join(lines)


def collect():
    return {
        'mixed122.json':(PROFILE/'expedition_mixedRelease/route.json').read_text(),
        'full122.json':(PROFILE/'route_all_test/complete.json').read_text(),
        'relief122.json':(SESSION/'relief/snaps/relief_logic/review.json').read_text(),
        'full122.txt':logs('expedition','end_to_end','postgame'),
        'relief122.txt':logs('relief')
    }


def check_balance(observed, expected):
    assert len(observed)==len(expected)==6
    for left,right in zip(observed,expected):
        assert abs(left-right)<1e-4,(left,right)


def check(values):
    for text in values.values():
        assert '/Users/' not in text and '/home/' not in text
    buy,whole,alt=[json.loads(values[k+'.json']) for k in ('mixed122','full122','relief122')]
    assert not (buy['error'] or whole['error'] or alt['error'])
    assert [row['id'] for row in buy['rows']]==list(range(1,10))
    assert buy['rows'][0]['price']==280
    assert buy['expedition']['elapsed']==whole['initial']
    assert [x[0] for x in whole['stops']]==list(range(1,501))
    assert whole['zones']==[25,80,70,35,45,65,60,120]
    assert whole['won'] and whole['ride'] and whole['loads']>=14
    now=whole['now']
    assert now['bag']==now['stock']==now['water']==0.
    check_balance(whole['produced'],whole['processed'])
    assert abs(math.fsum(whole['processed'])-now['sold'])<.0001
    assert abs(now['mined']-now['sold'])<.0001
    assert 'Полигон 57 проверок' in values['full122.txt']
    assert alt['cleared']==alt['lit']==500 and alt['ride'] and alt['won']
    assert alt['rare']==11 and sorted(alt['orders'])==list(range(8))
    assert abs(alt['balance']-(alt['initial']+alt['earned']-alt['fees']))<.0001
    check_balance(alt['produced'],alt['melted'])
    assert abs(sum(alt['melted'])-alt['sold'])<.0001
    print('Покупок',len(buy['rows']),'вагонов',sum(whole['zones']),'проверок сортов',whole['checked_sorts'])
    print('Прямой маршрут, с',round(now['elapsed'],2),'с меню',round(buy['expedition']['frames']/buy['physics']+whole['seconds'],2))
    print('Продано, л',round(now['sold'],2),'счёт, ₽',round(now['money'],2),'погрешность, кг',whole['max_error'])
    print('Смена, с',round(alt['active'],2),'проверок',alt['checks'],'загрузок',alt['loads'])


if __name__=='__main__':
    parser=ArgumentParser(description=__doc__)
    parser.add_argument('--refresh',action='store_true')
    args=parser.parse_args()
    if args.refresh:
        data=collect()
    else:
        data={name:(OUT/name).read_text() for name in ('mixed122.json','full122.json','full122.txt','relief122.json','relief122.txt')}
    check(data)
    if args.refresh:
        OUT.mkdir(exist_ok=True,parents=True)
        for key,text in data.items():
            (OUT/key).write_text(text,encoding='utf-8')

