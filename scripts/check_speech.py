"""Сверка записанного тестового микса с файлами речи и моментами субтитров.

Вход — папка mix.wav и mix_cues.json из chapter_mix -- synced.
Используются только стандартная библиотека Python и исходные WAV проекта.
"""
from argparse import ArgumentParser
from array import array
import json
from math import sqrt
from pathlib import Path
import re
from statistics import median
import sys
import wave

TRACKS = Path(__file__).resolve().parents[1] / 'audio' / 'chapter'


def pcm(path):
    with wave.open(str(path), 'rb') as f:
        if f.getsampwidth() != 2 or f.getnchannels() not in (1, 2):
            raise ValueError(f'Требуется 16-битная запись PCM · {path.name}')
        values = array('h', f.readframes(f.getnframes()))
        if sys.byteorder != 'little':
            values.byteswap()
        return values[::f.getnchannels()], f.getframerate()


def locate(mix, voice, voice_rate, rate, a, b, center, window, stride, shift=1):
    """Совпадение формы сигнала при разной громкости и частоте дискретизации."""
    offsets = range(a, b, stride)
    pitch = voice_rate / rate
    positions = [t * pitch for t in offsets]
    model = [voice[int(t)] + (voice[min(len(voice)-1, int(t)+1)]-voice[int(t)])*(t-int(t))
             for t in positions]
    size = len(model)
    if size < 4:
        raise ValueError('Недостаточно звучащих отсчётов')
    mean = sum(model) / size
    reference = [(i, s-mean) for i, s in zip(offsets, model)]
    amplitude = sum(u*u for _, u in reference)
    best = (-2., 0)
    for k in range(max(-a, center-window), min(center+window+1, len(mix)-b+1), shift):
        total = energy = 0
        value = 0.
        for i, ref in reference:
            v = mix[k+i]
            total += v
            energy += v*v
            value += v*ref
        mass = energy - total*total/size
        if mass > 0 and amplitude > 0:
            best = max(best, (value / sqrt(amplitude*mass), k))
    return round(best[0], 5), best[1]


def line(mix, rate, place, code, moment, span):
    if not re.fullmatch('v[0-9]{2,3}', code):
        raise ValueError(f'Неизвестный ключ речи {code}')
    voice, source_rate = pcm(TRACKS / (code+'.wav'))
    block = source_rate // 100
    energy = [sum(x*x for x in voice[j:j+block:4]) for j in range(0, len(voice), block)]
    peak = max(energy)
    active = [k for k, power in enumerate(energy) if power > peak*.0085]
    if not active:
        raise ValueError(f'Тишина в файле {code}')
    pos = round(moment * rate)
    count = int(len(voice)*rate/source_rate)
    a = round(active[0]*block*rate/source_rate)
    b = min(count, round((active[-1]+1)*block*rate/source_rate))
    mid = round(energy.index(peak)*block*rate/source_rate)
    lo, hi = max(a, mid-rate//8), min(b, mid+rate//8)
    # Сначала определяем положение громкого участка в пределах ±140 мс.
    # Затем уточняем до одного отсчёта и проверяем края независимо.
    _, rough = locate(mix, voice, source_rate, rate, lo, hi, pos, round(.14*rate), 59, 5)
    score, fine = locate(mix, voice, source_rate, rate, lo, hi, rough, 8, 21)
    full, lag = locate(mix, voice, source_rate, rate, a, b, fine, 5, 31)
    left, start = locate(mix, voice, source_rate, rate, a, min(b, a+round(rate*.3)), fine, 12, 9)
    right, end = locate(mix, voice, source_rate, rate, max(a, b-round(rate*.3)), b, fine, 12, 9)

    def offset(sample):
        return round((sample-pos)*1000/rate, 2)

    return dict(place=place, voice=code, cue=round(moment, 4), duration=round(len(voice)/source_rate, 4),
                caption_sec=round(span, 4), peak=score, full=full, start=left, end=right,
                offset_ms=offset(lag), start_ms=offset(start), end_ms=offset(end),
                end_delta_ms=round((end+b-pos)*1000/rate-span*1000, 2))


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path, help='Каталог записи chapter_mix')
    parser.add_argument('--report', type=Path, help='Записать результаты в JSON')
    parser.add_argument('--silent', action='store_true', help='Проверить отсутствие исходной речи в версии с субтитрами')
    args = parser.parse_args()
    mix, rate = pcm(args.folder/'mix.wav')
    cues = json.loads((args.folder/'mix_cues.json').read_text(encoding='utf-8'))
    rows = [line(mix, rate, place, code, block['start']+start, end-start)
            for place, block in cues.items() for code, start, end in block['lines']]
    if not rows or 'stop' not in cues:
        raise ValueError('Нужна полная запись со звуком')
    summary = dict(entries=len(rows), different=len({r['voice'] for r in rows}), hz=rate,
                   duration=round(len(mix)/rate, 5), clock_sec=cues['stop']['start'],
                   peak=max(map(abs, mix)), clipped=sum(abs(x) >= 32767 for x in mix),
                   median_offset=median(r['offset_ms'] for r in rows),
                   max_absolute_ms=max(abs(r['offset_ms']) for r in rows),
                   weakest=min(r['full'] for r in rows))
    if args.silent:
        summary['strongest'] = max(r['full'] for r in rows)
        summary['silent'] = True
        print('Сверено {entries} строк с {different} записями · {duration:.3f} с, '
              'максимальное совпадение {strongest:.3f}, перегрузок {clipped}'.format(**summary))
        if args.report:
            args.report.write_text(json.dumps(dict(summary=summary, takes=rows), indent=2)+'\n', encoding='utf-8')
        if (summary['strongest'] >= .25 or summary['clipped'] or not summary['peak']
                or abs(summary['duration']-summary['clock_sec']) > .1):
            raise SystemExit('Проверьте дорожки и время сцен')
        return
    print('Реплик {entries}, записей {different}, длительность {duration:.3f} с, '
          'наибольший сдвиг {max_absolute_ms:.2f} мс, корреляция от {weakest:.3f}'.format(**summary))
    if args.report:
        args.report.write_text(json.dumps(dict(summary=summary, takes=rows), indent=2)+'\n', encoding='utf-8')
    bad = [r for r in rows if r['full'] < .5 or min(r['start'], r['end']) < .25
           or abs(r['offset_ms']) > 75 or r['end_delta_ms'] > 60]
    for r in bad:
        print('{place} {voice} · совпадение {full} · сдвиг {offset_ms} мс · '
              'конец голоса относительно конца строки {end_delta_ms} мс'.format(**r))
    if bad or summary['clipped'] or abs(summary['duration']-summary['clock_sec']) > .1:
        raise SystemExit('Проверьте звук и время реплик')


if __name__ == '__main__':
    main()
