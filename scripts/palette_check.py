"""Воспроизводимая проверка цветов и контраста сплошных пар. Кадры смотрим отдельно."""
from pathlib import Path
import json
import re
import sys

ROOT=Path(__file__).resolve().parents[1]
src=(ROOT/'ui/ink.gd').read_text()
names='DARK INK PANEL CONTROL OVER LINE PAPER SUB SILVER DIM AMBER BRASS LIGHT SELECTED EDGE FOCUS_BG ACCENT BOUNDARY RAIL LOCKED SHINE VARNISH'.split()
labels='фон верх панель кнопка наведение линия текст подпись описание вторичный цена выделение успех выбор контур фокус акцент граница связь закрыто подсветка игра'.split()
maps=dict(zip(('pine','signal'),src.split('class Road:')))
result={}


def lum(value):
    rgb=[int(value[n:n+2],16)/255 for n in (1,3,5)]
    linear=[u/12.92 if u<.04045 else ((u+.055)/1.055)**2.4 for u in rgb]
    return sum(k*v for k,v in zip((.2126,.7152,.0722),linear))


def contrast(col1,col2):
    l1,l2=sorted(map(lum,(col1,col2)))
    return (l2+.05)/(l1+.05)


for name,body in maps.items():
    palette=dict(re.findall(r'const (\w+)=Color\("(#[0-9a-f]{6})"\)',body))
    approved={label:palette[k] for label,k in zip(labels,names)}
    if len(sys.argv)>1:
        expected=json.loads(Path(sys.argv[1]).read_text())[name]
        assert approved==expected,(name,[(k,v,expected[k]) for k,v in approved.items() if expected[k]!=v])
    pairs=['PAPER:INK','SUB:PANEL','AMBER:INK','DIM:PANEL','PAPER:CONTROL','PAPER:OVER','PAPER:SELECTED','PAPER:FOCUS_BG','LIGHT:PANEL','BRASS:PANEL','DARK:BRASS']
    ratios={k:round(contrast(*[palette[c] for c in k.split(':')]),2) for k in pairs}
    assert min(ratios.values())>=4.5,ratios
    print(name,len(approved),ratios)
    result[name]={'цвета':approved,'контраст':ratios}
directory=ROOT/'docs/measurements/snow'
directory.mkdir(parents=True,exist_ok=True)
(directory/'palette.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
