"""Внешние проверки замечаний после stations-play. Для каждого этапа нужен новый профиль."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import time

from qa_package import GODOT, ROOT, work_area
from station_preview import preview_identity


def short_writes(build, platform, run_id, samples):
    """Имитируем малую квоту только в дочернем Godot, без заполнения диска."""
    import resource
    directory = ROOT / ".cache/audit_short" / build / platform / run_id
    directory.mkdir(parents=True, exist_ok=False)
    pack = ROOT / "builds" / build / ("windows/FrozenLine.exe" if platform == "windows"
                                      else "mac/Замёрзший поезд.app/Contents/Resources/FrozenLine.pck")
    profile = ("Library/Application Support" if sys.platform == "darwin" else "data")
    cases = []
    length = 0
    for label in ("normal", "half", "last_block", "last_byte"):
        home = directory / label
        data = home / profile / preview_identity(build)[0]
        data.mkdir(parents=True)
        main = data / "railway.sav"
        backup = data / "railway.sav.bak"
        previous = samples / "halt_interruption/before.sav"
        source = samples / "halt_interruption/trip.sav"
        shutil.copyfile(source, main)
        shutil.copyfile(previous, backup)
        limit = {"normal": 0, "half": length//2, "last_block": length-2048, "last_byte": length-1}[label]

        def restrict_file_size():
            signal.signal(signal.SIGXFSZ, signal.SIG_IGN)
            resource.setrlimit(resource.RLIMIT_FSIZE, (limit, limit))

        cmd = [GODOT, "--headless", "--audio-driver", "Dummy", "--main-pack", pack,
               "--script", ROOT / "tests/save_short.gd", "--", "short" if limit else "normal"]
        log = home / "log.txt"
        env = dict(os.environ, HOME=str(home), CFFIXED_USER_HOME=str(home),
                   XDG_DATA_HOME=str(home / "data"), XDG_CACHE_HOME=str(home / "cache"),
                   XDG_CONFIG_HOME=str(home / "config"))
        with log.open("w") as stream:
            result = subprocess.run(cmd, cwd=home, stdout=stream, stderr=subprocess.STDOUT, env=env,
                                    preexec_fn=restrict_file_size if limit else None, timeout=600)
        text = log.read_text(errors="replace")
        if result.returncode or "preserved=true" not in text or "ERROR:" in text or "WARNING:" in text:
            raise SystemExit(f"Проверьте короткую запись · {log}")
        if not limit:
            length = main.stat().st_size
            assert length > 65536 and backup.read_bytes() == source.read_bytes()
        else:
            assert main.read_bytes() == source.read_bytes() and backup.read_bytes() == previous.read_bytes()
            assert (data / "railway.sav.tmp").stat().st_size == limit
        cases.append(dict(case=label, size=length, quota=limit, exit=result.returncode, intact=True))
        print(f"Короткая запись · {label} · {limit or length}/{length} байт · проверено")
    (directory / "checks.json").write_text(json.dumps(cases, indent=2) + "\n")


def run_tests(build, platform, stage, run_id, samples):
    group = ROOT / ".cache" / "audit_results" / build / platform / run_id / stage
    group.mkdir(parents=True, exist_ok=False)
    results = []
    profile_name = preview_identity(build)[0]

    def series(test, commands, window="", fixture=None, label=""):
        # Команды внутри серии используют один и тот же одноразовый профиль.
        name = "_".join(part for part in (run_id, stage, test, label, window) if part)
        folder = work_area(build, platform, name, test)
        folder.mkdir(parents=True, exist_ok=False)
        if fixture:
            src, dst = fixture
            source = samples / src
            target = folder / "home" / ("Library/Application Support" if sys.platform == "darwin" else "data") / profile_name / dst
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, target)
        for n, args in enumerate(commands):
            key = f"{n+1:02d}"
            log = folder / key / "log.txt"
            cmd = [sys.executable, str(ROOT / "scripts/qa_package.py"), build, platform, test,
                   "--isolated", name, "--label", key, "--rate", "60", "--timeout", "1200"]
            if window:
                cmd += ["--window", window]
            start = time.monotonic()
            result = subprocess.run(cmd + ["--"] + args.split(), cwd=ROOT)
            raw = log.read_text(errors="replace") if log.exists() else ""
            short = raw.strip().splitlines()[-1][:190] if raw.strip() else ""
            warnings = [s for s in raw.splitlines() if "WARNING:" in s]
            results.append(dict(test=test, args=args, window=window, exit=result.returncode,
                                seconds=round(time.monotonic()-start, 3), result=short,
                                warnings=warnings, log=log.relative_to(ROOT).as_posix()))
            (group / "checks.json").write_text(json.dumps(results, ensure_ascii=False, indent=2) + "\n")
            if result.returncode or not raw.strip():
                raise SystemExit(f"Прервано на проверке {test} {args} · {log}")

    small = "960x540"
    wide = "1280x800"
    trip = "halt_interruption/trip.sav"
    if stage == "p1":
        short_writes(build, platform, run_id, samples)
        series("save_schema", ["cases"])
        series("save_schema", ["game", "reopen"], label="game")
        for mode in ("auto", "close", "discard", "cinematic", "home"):
            series("save_failure", ["close", "reload"] if mode == "close" else [mode],
                   small if mode == "home" else "", label=mode)
        series("audit_recovery", ["fail", "retry", "verify"], fixture=(trip, "audit_recovery/original.sav"))
        series("audit_recovery", ["depart", "return"], label="motion",
               fixture=("halt_interruption/before.sav", "audit_recovery/original.sav"))
        series("episode_pause", ["write", "reopen"], small, (trip, "episode_pause/original.sav"))
    elif stage == "stations":
        series("relay_intake", ["wait", "resume", "cases"], small)
        series("relay_edge", ["place", "reopen"], small, ("route_all_test.sav", "edge_source.sav"))
        series("halt_bookmarks", ["write pins", "resume pins"], small)
        for size in (small, wide):
            series("halt_bus_notes", ["", "resume"], size)
            series("read_instruments", ["", "resume"], size)
    elif stage == "menus":
        for size in (small, wide):
            series("menu_keys", ["new", "resume"], size)
            series("audit_pack_goals", ["", "resume"], size)
        for size in (small, wide, "1920x1080"):
            series("large_hud", ["", "resume"], size)
    elif stage == "scenes":
        series("gate_memory", ["", "resume"], wide)
        for size in (small, wide):
            movement = "still" if size == small else ""
            series("audit_story_pause", [movement, movement+" resume"], size,
                   ("route_all_test.sav", "route_all_test.sav"))
            series("audit_gate_picture", ["", "reopen"], size)
        series("audit_snow_exit", ["кадр"], small)
    elif stage == "late":
        series("halt_lake_work_route", [f"{mode} visit{phase}" for mode in ("regular", "skip", "local")
                                       for phase in ("", " reopen")])
    count = sum(len(item["warnings"]) for item in results)
    print(f"Готово · {stage} · процессов {len(results)} · предупреждений {count} · {group}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("build")
    parser.add_argument("platform", choices=["mac", "windows"])
    parser.add_argument("stage", choices=["p1", "stations", "menus", "scenes", "late"])
    parser.add_argument("run_id")
    parser.add_argument("--samples", type=Path, help="Папка изолированного прогона halt_journey и halt_interruption")
    args = parser.parse_args()
    if not re.fullmatch(r"stations-audit(?:-[a-zA-Z0-9_-]+)?", args.build):
        parser.error("Нужен экспорт с отдельной папкой FrozenLine-Audit")
    if not re.fullmatch(r"[a-zA-Z0-9_-]+", args.run_id):
        parser.error("Задайте отдельное короткое имя серии")
    if sys.platform not in ("darwin", "linux"):
        parser.error("Для этого стенда требуется Mac или Linux с установленным Godot 4.8")
    files = {"p1": "halt_interruption/trip.sav", "scenes": "route_all_test.sav"}
    if args.stage in files:
        if not args.samples or not (args.samples / files[args.stage]).is_file():
            parser.error(f"Укажите --samples с контрольной точкой {files[args.stage]}")
        if args.stage == "p1" and not (args.samples / "halt_interruption/before.sav").is_file():
            parser.error("Нужна также контрольная точка halt_interruption/before.sav")
        paths = [args.samples / files[args.stage]]
        if args.stage == "p1":
            paths.append(args.samples / "halt_interruption/before.sav")
        if any(ROOT / ".cache" not in path.resolve().parents for path in paths):
            parser.error("Копировать можно только контрольные точки из .cache")
    run_tests(args.build, args.platform, args.stage, args.run_id, args.samples)


if __name__ == "__main__":
    main()
