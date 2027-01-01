"""Внешние проверки готовой игры. Рабочий каталог и домашний профиль изолированы."""
import argparse
import os
import subprocess
import sys
import shutil
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get('GODOT','/Applications/Godot.app/Contents/MacOS/Godot')
CHECKS = ('release_check', 'expedition', 'expedition_tech', 'end_to_end', 'postgame', 'novice', 'field_door',
          'field_trip', 'dockets', 'rarities', 'late_routes', 'relief', 'final_view', 'ui_game', 'station_trip', 'advanced_line',
          'relay_team','optics','guide','previous_release','slots','session_test','shoulder','first_light','benefits',
          'research_ui','shortcuts','atlas','tutorial','station_talk','receipt','cashbook','foundry_grid','foundry_field','stress','station_legacy','shift','station_return','pipeline','prototype_run','recovery','pause_render','snow_walk','palette','delivery_view','snow_state','link_run','relay_puzzle','loading','lintel','title_exit','choice_trip','cab_reading','frame_trip','dispatch_boost','notes_drive',
          'comb_drive','line_safety','drive_cost','line_book','working_route','sight_drive','tool_stand','field_hook','field_resonance','field_lanes','field_soundings','field_receiver',
          'trial_base','trial','trial_house','trial_legacy','trial_audio','entry_replay','entry_view','entry_checks',
          'chapter_air','chapter_brigade','chapter_contacts','chapter_flow','chapter_grip','chapter_guard',
          'chapter_legacy','chapter_production','chapter_mix','chapter_pickup','chapter_pilot','field_pilot_shift','chapter_play','chapter_resume','chapter_take','cut_rate','chapter_view','chapter_world',
          'crossing_view','reels_view','switchboard_view','acting','sharp_view','tech_ride','tech_safety','tech_frame','tech_comb',
          'tech_cash','tech_compare','through_compare','wire_route','chapter_bridge','crew_case','chapter_reopen','drive_through','depart_reopen',
          'deductions','through_origin','through_return','line_panel','line_workshop','line_branch','line_posts','last_reel','line_frost',
          'line_offer','line_foley','line_detours','line_retake','twin_trip','hood_borey','hood_compare','hood_finish','hood_guard','hood_lane','hood_return','hood_route')
SUPPORT = ('drive_record','through_line','line_fixture','line_input')
BAD = ('SCRIPT ERROR','SHADER ERROR','Ошибка сравнения', 'ERROR:', 'Failed to load ', 'resources still in use', 'ObjectDB instances were leaked')


def prepare(work):
    folder=work/'outside'
    folder.mkdir(exist_ok=True,parents=True)
    (work/'snaps').mkdir(exist_ok=True)
    for check in CHECKS + SUPPORT:
        path=ROOT/('ice/tests' if check.startswith('entry_') else 'tests')/f'{check}.gd'
        src=path.read_text()
        # Меняются только адреса сценариев и папка отчёта. res:// игровых
        # ресурсов остаётся внутри экспортированного пакета.
        src=src.replace('res://tests/',folder.as_posix()+'/').replace('res://ice/tests/',folder.as_posix()+'/')
        src=src.replace('res://.cache/ice123/',(work.parent/'ramp_data').as_posix()+'/')
        src=src.replace('res://.cache/trial123/seed/','user://reference/')
        src=src.replace('res://.cache/',(work/'snaps').as_posix()+'/')
        (folder/path.name).write_text(src)
    return folder


def run(cmd,root,log,env,limit):
    with log.open('wb') as out:
        try:
            r=subprocess.run(cmd,cwd=root,env=env,stdout=out,stderr=subprocess.STDOUT,timeout=limit)
        except subprocess.TimeoutExpired:
            raise SystemExit(f'Проверка превысила {limit} с · {log}')
    content=log.read_text(errors='replace')
    errors=[s for s in content.splitlines() if any(item in s for item in BAD)]
    if r.returncode or errors:
        print(log,'статус',r.returncode)
        print('\n'.join(errors[:9]) if errors else content[-880:])
        raise SystemExit(2)
    return content


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('version')
    parser.add_argument('platform',choices=['mac','windows'])
    parser.add_argument('scenario',choices=list(CHECKS)+['native'])
    parser.add_argument('--window',type=str,default='')
    parser.add_argument('--rate',type=int,default=30)
    parser.add_argument('--timeout',type=int,default=2700)
    parser.add_argument('--label',default='')
    parser.add_argument('--isolated',default='')
    args,tail=parser.parse_known_args()
    for key in [args.label,args.version,args.isolated]:
        assert re.fullmatch(r'[\w.-]*',key) and key not in ('.','..')
    if args.window:assert re.fullmatch(r'\d+x\d+',args.window)
    win=args.platform=='windows'
    prefix=ROOT/'builds'/args.version
    app=prefix/'mac/Замёрзший поезд.app/Contents'
    pack=prefix/'windows/FrozenLine.exe' if win else app/'Resources/FrozenLine.pck'
    assert pack.is_file(), pack
    fname=args.label or args.scenario
    home=ROOT/'.cache'/('qa-'+args.version)/args.platform/(args.isolated or 'session')
    work=home/fname
    work.mkdir(parents=True,exist_ok=True)
    assert ROOT/'.cache' in work.resolve().parents
    profile=home/'home'
    profile.mkdir(exist_ok=True)
    env=os.environ.copy()
    env.update(HOME=str(profile),CFFIXED_USER_HOME=str(profile),
               XDG_CONFIG_HOME=str(profile/'config'),XDG_DATA_HOME=str(profile/'data'),
               XDG_CACHE_HOME=str(profile/'cache'))
    if args.scenario in ['trial_legacy','field_lanes','field_soundings','field_receiver']:
        game_home=profile/'Library/Application Support/FrozenLine' if sys.platform=='darwin' else profile/'data/FrozenLine'
        ref=game_home/'reference'
        ref.mkdir(parents=True,exist_ok=True)
        for src in game_home.glob('crossing_*.sav'):
            if not (ref/src.name).exists():shutil.copy(src,ref/src.name)
    script=prepare(work)/f'{args.scenario}.gd'
    log=work/'log.txt'
    if args.scenario=='native':
        if win:
            wine=os.environ.get('WINE64') or shutil.which('wine64') or shutil.which('wine')
            if not wine:
                raise SystemExit('Для этой проверки Windows через Wine укажите WINE64.')
            env.update(WINEPREFIX=str(home/'prefix'),WINEDEBUG='-all',
                       WINEDLLOVERRIDES='mscoree,mshtml=')
            cmd=[wine,str(pack)]
        else:
            cmd=[str(app/'MacOS/FrozenLine')]
        cmd+=['--quit-after','180','--verbose']
    else:
        cmd=[GODOT,'--main-pack',str(pack),'--script',str(script)]
    cmd+=['--audio-driver','Dummy']
    # Аудиосервер живёт по настенным часам. С ним ограничиваем реальный FPS.
    if args.scenario=='chapter_mix' and 'synced' in tail:
        assert args.window and args.rate==60
        cmd+=['--write-movie', str(work/'timing.avi'), '--fixed-fps','60','--disable-vsync']
    elif args.scenario in ['title_exit','chapter_reopen','depart_reopen','trial_audio','chapter_mix','chapter_take','cut_rate']:
        cmd+=['--max-fps',str(args.rate or 60)]
    elif args.rate:cmd+=['--fixed-fps',str(args.rate)]
    if args.scenario in ['chapter_resume','chapter_play','wire_route','crew_case','line_offer'] and 'sampled' in tail:cmd+=['--disable-render-loop']
    if args.scenario in ['tech_frame','tech_comb','tech_ride'] and 'reel' in tail:cmd+=['--disable-render-loop']
    if args.window:cmd+=['--windowed','--resolution',args.window,'--position','3520,2420']
    else:cmd+=['--headless']
    if args.scenario=='release_check':
        cmd+=['--',str(work)]
    elif args.scenario=='native':
        cmd+=['--','--silent']
    else:
        if tail[:1]==['--']:tail=tail[1:]
        if tail:cmd+=['--']+tail
    print(args.platform, fname, '→', log, flush=True)
    content=run(cmd,work,log,env,args.timeout)
    if args.scenario=='release_check':
        assert 'Готово · старт, магазин' in content
        if args.window:
            for file in ['station.png','shop.png']: assert (work/file).stat().st_size>50000
    if args.scenario=='native':
        assert 'Godot Engine' in content and ('main.gdc' in content or 'main.scn' in content)
        print('Загружена главная сцена, выход по лимиту кадров')
    else:
        print(content[-370:])

if __name__=='__main__':
    main()

