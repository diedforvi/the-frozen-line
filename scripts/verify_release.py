"""Перечень файлов собственного открытого пакета Godot 4.8, без распаковки игры."""
import argparse
import json
import plistlib
import re
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKIP_DIRS = {"tests", "docs", "tools", "scripts", "builds", ".cache", ".git", "qa.tmp", ".github", "__pycache__"}
SKIP_TYPES = {".sav", ".bak", ".cfg", ".p12", ".pem", ".key", ".md", ".dat", ".tpz", ".zip", ".tmp", ".log", ".py", ".sh", ".pyc", ".docx", ".pdf", ".avi", ".dmg", ".mp4"}


def catalog(path: Path):
    with path.open('rb') as src:
        src.seek(0, 2)
        extent = src.tell()
        offset = 0
        if path.suffix == '.exe':
            src.seek(-12, 2)
            space, tag = struct.unpack('<Q4s', src.read(12))
            assert tag == b'GDPC' and 0 < space < extent - 12
            offset = extent - space - 12
            src.seek(0)
            assert src.read(2) == b'MZ'
            src.seek(0x3c)
            src.seek(struct.unpack('<I', src.read(4))[0])
            assert src.read(6) == b'PE\x00\x00\x64\x86', 'Требуется x86-64'
        src.seek(offset)
        tag, fmt, major, minor, patch, flags, base, index = struct.unpack('<4sIIIIIQQ', src.read(40))
        assert tag == b'GDPC' and fmt == 4 and major == 4 and minor == 8 and flags == 2
        assert base < index < extent - offset
        src.seek(offset + index)
        num, = struct.unpack('<I',src.read(4))
        assert 0 < num <= 30000
        manifest = {}
        for _ in range(num):
            length, = struct.unpack('<I',src.read(4))
            assert 0 < length < 65536
            name = src.read(length).rstrip(b'\x00').decode('utf-8')
            at, size, _, options = struct.unpack('<QQ16sI', src.read(36))
            assert options == 0 and base+at+size <= index
            assert name not in manifest
            manifest[name] = size
    return manifest


def station_requirements():
    files = {'core/halts.gdc', 'station/stops/stop.gdc', 'station/stops/draisine.gdc',
             'station/stops/speech.gdc', 'station/stops/tasks.gdc', 'station/stops/yard_talk.gdc', 'station/stops/conversation.gdc',
             'ui/stop_book.gdc', 'ui/yard_plan.gdc', 'ui/halt_panels.gdc', 'ui/halt_optics_plate.gdc',
             'story/reels/interview.res', 'story/reels/ticket.res',
             'audio/foley/field_work.res', 'audio/foley/scene_contacts.res', 'audio/foley/room_tone.res'}
    files.update('station/models/stop_%03d.scn' % n for n in (1, 66, 149, 194, 236, 281, 353, 500))
    return files


def verify_files(manifest, required):
    missing = required - set(manifest)
    assert not missing, sorted(missing)
    for name in manifest:
        p = Path(name)
        assert not SKIP_DIRS.intersection(p.parts), name
        assert name == ".godot/global_script_class_cache.cfg" or p.suffix not in SKIP_TYPES, name
        assert 'lost-bitcoin' not in name.lower() and 'railway.sav' not in name, name
        if 'core/halts.gdc' in required:
            assert not re.fullmatch(r'(?:v[0-9]+|broken)\.wav(?:\.import|-[0-9a-f]+\.sample)?', p.name), name


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("name")
    parser.add_argument("--prior", action="store_true",help="Сборка до комплектации уведомлений")
    args = parser.parse_args()
    base = ROOT / 'builds' / args.name
    app = base / 'mac/Замёрзший поезд.app/Contents'
    plist = plistlib.loads((app / 'Info.plist').read_bytes())
    version = plist['CFBundleShortVersionString']
    assert plist["CFBundleExecutable"] == 'FrozenLine'
    binary = app / 'MacOS/FrozenLine'
    mac = catalog(app/'Resources/FrozenLine.pck')
    winpath = base/'windows/FrozenLine.exe'
    win = catalog(winpath)
    required = {
        'project.binary','main.gdc','main.tscn.remap','world/journey.gdc',
        'station/models/vera.scn','station/models/timur.scn','station/models/yard.scn',
        'ui/fonts/Manrope-LICENSE.txt','ui/fonts/Unbounded-LICENSE.txt',
        'audio/station.mp3.import','audio/aurora.mp3.import','audio/forest.mp3.import',
        'core/rail_net.gdc','core/session.gdc','core/swarm.gdc',
    }
    if not args.prior:
        required |= {'core/pilot.gdc','ui/NOTICES.txt','world/departure.gdc','fleet/shift.gdc',
                     'core/work_orders.gdc','core/optics.gdc','ui/switchyard.gdc'}
    if version in ('1.2.1','1.2.2','1.2.3','1.3.0','1.4.0','1.5.0') and not args.prior:
        required |= {'core/ledger.gdc', 'core/post.gdc', 'ui/atlas.gdc', 'ui/personal.gdc',
                     'station/models/fox.res', 'station/consignment.gdc', 'station/voices.gdc',
                     'world/snow_mail.gdc', 'works/foundry/assembly.gdc', 'works/foundry/fire.gdc'}
    if version in ('1.2.2','1.2.3','1.3.0','1.4.0','1.5.0') and not args.prior:
        required |= {'world/powder.gdc','world/treads.gdc','world/wind.res','world/side_post.gdc','core/service_line.gdc',
                     'core/unload.gdc','station/notebook.gdc'}
    if version in ('1.2.3','1.3.0','1.4.0','1.5.0') and not args.prior:
        required |= {'core/comb.gdc', 'core/frost_gauge.gdc', 'ui/gauge.gdc', 'ui/strike_stand.gdc',
                     'core/special_tools.gdc', 'core/soundings.gdc', 'core/rail_frame.gdc', 'world/gantry.gdc',
                     'world/comb_track.gdc', 'core/route_notes.gdc', 'core/trial.gdc', 'ice/guide.gdc'}
    if version=='1.5.0' and not args.prior:
        required |= {'story/dispatcher.gdc','story/line_foley.gdc','story/line_text.gdc','story/line_post.gdc',
                     'story/last_reel.gdc','story/line_projector.gdc','ui/line_paths.gdc','ui/dispatcher.gdc',
                     'ui/line_table.gdc','ui/line_audio.gdc','ui/line_titles.gdc','core/route_line.gdc',
                     'core/line_work.gdc','core/steam_hood.gdc','ui/line_samples.gdc',
                     'core/twin_head.gdc','world/twin_rail.gdc','world/steam_gallery.gdc'}
    if version in ('1.4.0','1.5.0') and not args.prior:
        required |= {'story/recorder.gdc', 'story/post_bay.gdc', 'story/exchange.gdc', 'core/wire.gdc'}
        required.update('audio/chapter/v%02d.wav.import' % n for n in range(41,57))
    if version in ('1.3.0','1.4.0','1.5.0') and not args.prior:
        required |= {'story/director.gdc', 'story/sequence.gdc', 'core/chapter.gdc', 'ui/episode.gdc',
                     'story/crossing.gdc', 'story/platform.gdc', 'story/reels.gdc', 'story/brigade.gdc',
                     'story/receiver.gdc', 'story/telephone.gdc', 'story/switchboard.gdc', 'story/channel.gdc',
                     'story/pickup.gdc', 'story/reels/fingers.gdc', 'station/grasp.gdc', 'story/sound.gdc'}
        required.update('audio/chapter/v%02d.wav.import' % n for n in range(1,41))
        required.update('audio/chapter/'+n+'.wav.import' for n in
                        'air bell broken can glass jack knock pair paper project second snap spin tone'.split())
    # Состав 1.5.0 на диске проверяется со всеми старыми голосами.
    # В новых пакетах записи остаются только в исходниках.
    if 'core/halts.gdc' in mac or 'core/halts.gdc' in win:
        required -= {'audio/chapter/v%02d.wav.import' % n for n in range(1,57)}
        required.discard('audio/chapter/broken.wav.import')
        required |= station_requirements()
    if args.name=='stations-audit' or args.name.startswith(('stations-audit-','stations-veronika-')):
        required |= station_requirements() | {'ui/menu_focus.gdc','ui/save_failure.gdc',
                    'ui/line_land.gdc','ui/talk.gdc','station/stops/modules.gdc','core/slots.gdc',
                    'world/snow_motion.tres.remap'}
    for manifest in (mac,win):
        verify_files(manifest, required)
    # Godot подставляет идентификатор пресета в папку с бинарной сценой.
    def strip_id(name):
        return Path(name).name[-8:] if name.startswith(".godot/exported/") else name
    assert {strip_id(k) for k in mac} == {strip_id(k) for k in win}
    data = {"version":version,"mac":binary.stat().st_size,"win":winpath.stat().st_size,
            "resources_mac":len(mac),"resources_windows":len(win),"mandatory":sorted(required),
            "excluded":sorted(SKIP_DIRS|SKIP_TYPES)}
    for k in ('mac','win'):
        print(k, version, data[k], 'байт, ресурсов', len(mac if k=='mac' else win))
    report = ROOT / '.cache' / (args.name+'-contents.json')
    report.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
    print("Состав обеих версий проверен")

if __name__=="__main__":
    main()

