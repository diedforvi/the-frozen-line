"""Парные прогоны из двух пакетов. Базовые данные лежат в docs/measurements/snow."""
import argparse
import json
import math
import shutil
from pathlib import Path
from statistics import median,mean

root=Path(__file__).resolve().parents[1]
folder=root/'docs/measurements/snow'
folder.mkdir(exist_ok=True,parents=True)
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--capture',nargs=2,metavar=('ДО','ПОСЛЕ'))
args=parser.parse_args()
labels=['paceA','paceB','paceC','realtime']
versions=['before','after']
if args.capture:
    for key,source in zip(versions,args.capture):
        base=root/'.cache'/('qa-'+source)/'mac'/'session'
        for label in labels:
            path=base/label/'snaps/snow_walk60/motion.json'
            shutil.copyfile(path,folder/f'{key}_{label}.json')
        route=base/'outside/snaps/snow_step'
        shutil.copyfile(route/'motion.json',folder/f'{key}.json')
        target=root/'docs/screenshots/snow'/key
        target.mkdir(exist_ok=True,parents=True)
        for img in route.glob('*.png'):
            shutil.copyfile(img,target/img.name)
        print(key,source)

def stats(path):
    r=json.loads(path.read_text())
    assert r['checks']==2 and not r['errors'] and len(r['intervals'])==437
    t=sorted(f[0] for f in r['intervals'])
    assert r['stops'][0][3]<.009
    return {'частота':1000/mean(t),'медиана':median(t),'p95':t[math.ceil(.95*len(t))-1],
            'p99':t[math.ceil(.99*len(t))-1],'максимум':max(t),'длинные':sum(x>=34 for x in t),
            'расстояние':r['stops'][0][1],'высота':r['stops'][0][3]*1000,
            'треугольники':mean(f[2] for f in r['intervals']),'вызовы':mean(f[3] for f in r['intervals'])}

walks=[]
results={}
for key in versions:
    data={label:stats(folder/f'{key}_{label}.json') for label in labels}
    data['пары']={col:median(data[l][col] for l in labels[:3]) for col in data[labels[0]]}
    for l in ['пары','realtime']:
        print(key,l,[round(x,3) for x in data[l].values()])
    results[key]=data
    trip=json.loads((folder/f'{key}.json').read_text())
    assert trip['checks']==46 and trip['save']['same'] and not trip['errors']
    walks.append(trip)

for label in labels[:3]:
    a,b=[json.loads((folder/f'{key}_{label}.json').read_text()) for key in versions]
    assert all(f[1]==g[1] and f[-1]==g[-1] for f,g in zip(a['intervals'],b['intervals']))
assert walks[0]['stops']==walks[1]['stops'],'Расхождение траекторий'
print('Стоп-кадры и проходы совпали',len(walks[0]['stops']))
(folder/'summary.json').write_text(json.dumps(results,ensure_ascii=False,indent=2)+'\n')
