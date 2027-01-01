"""Сверка записанных результатов 1.5.0. Не запускает игру и не читает личные слоты."""
import json
from pathlib import Path

BASE = Path(__file__).resolve().parents[1] / 'docs/measurements/line150'


def read(name):
    return json.loads((BASE / (name + '.json')).read_text(encoding='utf-8'))


def run_length(stops, ticks):
    groups = []
    for no, frames in stops:
        if frames > ticks:
            continue
        if groups and groups[-1][1] == no - 1:
            groups[-1][1] = no
        else:
            groups.append([no, no])
    return groups


def haul():
    report = read('haul')
    start, end = report['cars']
    expected = set(range(start, end + 1))
    threshold = report['brief_max_ticks']
    assert threshold == 2 * report['physics_hz']
    for name in ['actual_140', 'classic_150', 'steam_150', 'both_150']:
        row = report[name]
        stops = row['time_ticks_by_car']
        assert stops == sorted(stops)
        all_cars = {no for no, _ in stops}
        assert len(stops) == len(all_cars) == row['stops']
        assert sum(ticks <= threshold for _, ticks in stops) == row['brief']
        alignments = 0
        changes = 0
        for section in row['special']:
            block = set(range(section['first'], section['last'] + 1))
            assert block and section['seconds'] > 0 and not (block & all_cars)
            all_cars.update(block)
            if section['what'] == 'Скоба':
                assert len(block) % 2 == 0
                alignments += len(block) // 2
            if section['what'] == 'Кожух':
                changes += section['changes']
        assert all_cars == expected and row['premiums'] == len(expected)
        assert changes == row['hood_switches'] and alignments == row['paired']
        groups = run_length(stops, threshold)
        assert [g for g in groups if g[1] - g[0] + 1 >= 10] == row['long_runs']
        assert max((j - i + 1 for i, j in groups), default=0) == row['longest']
        assert row['motion'] > 0 and row['free_play'] and row['reloads'] > 0
        assert row['max_error'] < 1e-5 and row['max_water_error'] < 1e-5
        print(name, '·', len(all_cars), 'вагонов · остановок', len(stops),
              '· коротких', row['brief'], '· наибольшая серия', row['longest'])
    assert report['proof']['mass_error'] < 1e-5 and report['proof']['money_error'] < .005
    assert len(report['proof']['production_change']) == 6
    quick = report['actual_140']['brief']
    assert quick == report['classic_150']['brief'] > report['steam_150']['brief'] > report['both_150']['brief']


def line():
    v = read('visits')
    fresh = read('continuous')
    assert v['late_140']['visits_at_clear'] == [499] * 3
    assert v['late_140']['journal_jumps'] == 4
    limits = v['late_150']['visits_at_clear']
    assert len(limits) == 10 and limits[-1] < 499
    assert limits == [n - 1 for n in v['late_150']['arrival']]
    assert all(0 < x < 1 for x in v['late_150']['guard_fraction'])
    for case in ('via_door', 'via_066'):
        clock = v[case]['clock']
        assert len(clock) == 3 and 0 < clock[0] < clock[1] < clock[2]
        assert v[case]['reloads'] and v[case]['checks']
    assert v['fresh_late']['visits_at_clear'] == limits
    assert v['fresh_early']['visits_at_clear'] == v['early_150']['visits_at_clear']
    for case in ('fresh_early', 'fresh_late'):
        row = v[case]
        assert v['via_door']['clock'][0] < row['seconds_to_rotor'] < row['clock'][0]
    for row in [v['early_150'], v['late_150'], v['fresh_early'], v['fresh_late'], fresh]:
        marks = row['visits_at_clear']
        assert len(marks) == len(limits) and marks == sorted(marks)
        assert all(q <= limit for q, limit in zip(marks, limits))
        assert not row['journal_jumps'] and not row['journal_frames']
        assert row['won'] and row['motion_m'] > 0 and row['free_play']
        assert row['sort_checks'] > 0 and row['max_kg_error'] < 1e-5 and row['max_water_error'] < 1e-5
        print('Участие по ходу расчистки', ' · '.join(map(str, marks)))
    assert len(fresh['tools']) == 9 and all(item['balance'] >= 0 for item in fresh['tools'])
    for row in [v['single'], v['shift_early'], v['shift_late']]:
        assert row['won'] and row['cleared'] == 500 and row['motion_m'] > 0
        assert not row['journal_frames'] and row['reloads'] and row['checks']
        assert len(row['calls']) + row['step_on_load'] == 10
        assert row['max_kg_error'] < 1e-5 and row['max_water_error'] < 1e-5
    assert v['single']['single_order'] and v['single']['calls'] == [max(138, k) for k in limits]
    bots = v['robot_stand']
    assert bots['preset'] and bots['premium_count'] == 19 and bots['reloads'] > 0
    assert bots['max_kg_error'] < 1e-5 and bots['max_water_error'] < 1e-5


if __name__ == '__main__':
    line()
    haul()
    print('Сводки согласованы')

