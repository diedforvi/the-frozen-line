"""Длительная проверка производственной базы с отдельным профилем на Mac."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import queue
import re
import shutil
import subprocess
import threading
import time

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / ".cache/audit_soak"


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def measure_process(pid):
    result = subprocess.run(["ps", "-axo", "pid=,rss=,comm="], check=True,
                            capture_output=True, text=True)
    rss_kib = 0
    peers = []
    for line in result.stdout.splitlines():
        details = line.strip().split(maxsplit=2)
        if len(details) != 3:
            continue
        process_id, resident, program = details
        if int(process_id) == pid:
            rss_kib = int(resident)
        elif Path(program).name in ("Godot", "FrozenLine"):
            peers.append(int(process_id))
    return rss_kib, peers


def host_sample():
    # NSProcessInfo сообщает категорию теплового состояния ОС, без температуры в градусах.
    sample = {"unix_time":time.time(), "load_1_5_15":os.getloadavg()}
    try:
        reading = subprocess.run(["/usr/bin/osascript", "-l", "JavaScript", "-e",
                                  'ObjC.import("Foundation"); String($.NSProcessInfo.processInfo.thermalState)'],
                                 capture_output=True, text=True, timeout=6)
        level = int(reading.stdout.strip())
        sample["thermal_state"] = ["номинальное","умеренное","серьёзное","критическое"][level]
    except (OSError, ValueError, IndexError, subprocess.TimeoutExpired):
        sample["thermal_state"] = None
    try:
        info = subprocess.check_output(["/usr/bin/pmset", "-g", "batt"], text=True, timeout=3)
        if "Battery Power" in info or "AC Power" in info:
            sample["power"] = "аккумулятор" if "Battery Power" in info else "сеть"
    except (OSError, subprocess.SubprocessError):
        pass
    return sample


def watch_host(trial, stopped):
    with (trial / "host.jsonl").open("x") as stream:
        while not stopped.is_set():
            print(json.dumps(host_sample(), ensure_ascii=False), file=stream, flush=True)
            stopped.wait(30)


def run(args):
    trial = OUT / args.label
    trial.mkdir(parents=True)
    profile = trial / "profile"
    game_folder = profile / "Library/Application Support" / args.profile
    game_folder.mkdir(parents=True)
    seed = game_folder / "soak_seed.sav"
    shutil.copyfile(args.seed, seed)
    pack = ROOT / "builds" / args.build / "mac/Замёрзший поезд.app/Contents/Resources/FrozenLine.pck"
    manifest = {"pack_sha256": digest(pack), "seed_sha256": digest(seed), "cycles": args.cycles,
                "work_seconds": args.work_seconds, "build": args.build, "profile":args.profile,
                "mode":args.depart or "soak", "trace_render":args.trace_render, "compare_pacing":args.compare_pacing,
                "platform": subprocess.check_output(["sw_vers"], text=True).strip()}
    (trial / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2))
    env = dict(os.environ, HOME=str(profile), CFFIXED_USER_HOME=str(profile))
    script = ROOT / "tests" / ("audit_soak_depart.gd" if args.depart else "audit_soak.gd")
    cmd = [args.godot, "--main-pack", str(pack), "--script", str(script),
           "--windowed", "--resolution", "1280x720", "--no-focus", "--audio-driver", "Dummy"]
    # При сравнении настройку вывода меняет сама игра.
    if not args.compare_pacing:
        cmd.extend(["--disable-vsync", "--max-fps", "60"])
    if args.verbose:
        cmd.append("--verbose")
    cmd.extend(["--", args.depart] if args.depart else ["--", str(args.cycles), str(args.work_seconds)])
    if args.trace_render:
        cmd.append("pacing" if args.compare_pacing else "render")
    started = time.monotonic()
    proc = subprocess.Popen(cmd, cwd=trial, env=env, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, bufsize=1)
    events = queue.Queue()
    observed_exit = []

    def observe_exit():
        proc.wait()
        observed_exit.append(time.monotonic())

    waiter = threading.Thread(target=observe_exit, daemon=True)
    waiter.start()

    def read_lines():
        for line in proc.stdout:
            events.put((time.monotonic(), line))
        events.put((time.monotonic(), None))

    reader = threading.Thread(target=read_lines, daemon=True)
    reader.start()
    host_stop = threading.Event()
    threading.Thread(target=watch_host, args=(trial,host_stop), daemon=True).start()
    current, cycle = "start", 0
    last_progress = started
    last_rss = 0.0
    close = None
    issues = []
    completed = set()
    land_exits = []
    with (trial / "engine.log").open("w") as log, (trial / "samples.jsonl").open("w") as samples:
        def record(row):
            print(json.dumps(row, ensure_ascii=False), file=samples, flush=True)

        try:
            while True:
                now = time.monotonic()
                if now-last_rss >= 1:
                    rss, peers = measure_process(proc.pid)
                    ready = time.monotonic()
                    record({"source": "ps", "elapsed": (now+ready)/2-started, "measurement_seconds":ready-now,
                            "cycle": cycle, "phase": current,
                            "rss_kib": rss, "other_game_pids": peers})
                    last_rss = now
                if now-last_progress > args.work_seconds+60 or (close and now-close>12):
                    issues.append("Превышено время ожидания. Снят стек процесса.")
                    subprocess.run(["sample", str(proc.pid), "1", "5", "-file", str(trial/"timeout.sample")],
                                   capture_output=True, timeout=15)
                    break
                try:
                    at, line = events.get(timeout=.05)
                except queue.Empty:
                    continue
                if line is None:
                    break
                log.write(line)
                log.flush()
                if "ERROR:" in line or "WARNING:" in line or line.startswith("SCRIPT ERROR"):
                    issues.append(line.strip())
                if not line.startswith("SOAK "):
                    continue
                value = json.loads(line.removeprefix("SOAK "))
                record(dict(value, source="game", elapsed=at-started))
                last_progress = at
                cycle = value["cycle"]
                if value["event"] == "fault":
                    issues.append(value["reason"])
                elif value["event"] == "land_exit":
                    land_exits.append(value)
                elif value["event"] == "begin":
                    current = value["phase"]
                elif value["event"] == "end":
                    completed.add((cycle, current))
                    current = "transition"
                elif value["event"] == "close":
                    close = at
                    current = "close"
                if value["event"] in ("close", "fault") or (value["event"]=="home" and cycle%5==0):
                    print(value, flush=True)
        finally:
            host_stop.set()
            if proc.poll() is None:
                try:
                    proc.wait(timeout=2)
                except subprocess.TimeoutExpired:
                    proc.terminate()
                    try:
                        proc.wait(timeout=3)
                    except subprocess.TimeoutExpired:
                        proc.kill()
                        proc.wait()
    waiter.join()
    finished = observed_exit[0]
    if digest(seed) != manifest["seed_sha256"]:
        issues.append("Исходный снимок изменился.")
    full = len(completed)==3*args.cycles
    if args.depart:
        full = len(land_exits)==(2 if args.depart=="home" else 1) and all(x["remaining"]==0 for x in land_exits)
    ok = not issues and proc.returncode==0 and close is not None and full
    result = {"ok": ok, "elapsed": finished-started, "close_seconds": finished-close if close else None,
              "exit_status": proc.returncode, "issues": issues, "phases": len(completed)}
    (trial/"result.json").write_text(json.dumps(result, indent=2, ensure_ascii=False))
    print(result, flush=True)
    return 0 if ok else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("build")
    parser.add_argument("label")
    parser.add_argument("seed", type=Path, help="Снимок производственного двора из tests/stress.gd внутри .cache")
    parser.add_argument("--profile", default="FrozenLine-Audit")
    parser.add_argument("--cycles", type=int, default=32)
    parser.add_argument("--work-seconds", type=int, default=40)
    parser.add_argument("--depart", choices=["loading","ready","home","drive"], help="Проверка фоновой загрузки на снимке у № 076")
    parser.add_argument("--verbose", action="store_true", help="Подробный журнал движка")
    parser.add_argument("--trace-render", action="store_true", help="Отдельный замер времени отрисовки и геометрии")
    parser.add_argument("--compare-pacing", action="store_true",
                        help="Сопоставить предел 60 кадров/с и вертикальную синхронизацию в каждой четвёрке циклов")
    parser.add_argument("--godot", default="/Applications/Godot.app/Contents/MacOS/Godot")
    args = parser.parse_args()
    if args.compare_pacing:
        if args.cycles < 8 or args.cycles % 4:
            parser.error("Нужны полные группы по четыре цикла, минимум две группы.")
        args.trace_render = True
    if args.depart and args.trace_render:
        parser.error("Замер отрисовки предназначен для повторных смен.")
    if not all(re.fullmatch(r"[a-zA-Z0-9_-]+", x) for x in (args.label, args.build, args.profile)):
        parser.error("Нужны имена без каталогов.")
    args.seed = args.seed.resolve(strict=True)
    if ROOT/".cache" not in args.seed.parents or args.cycles<1 or args.work_seconds<2:
        parser.error("Проверьте путь к контрольной точке и продолжительность.")
    if (OUT/args.label).exists():
        parser.error("Каталог опыта уже занят.")
    return run(args)


if __name__ == "__main__":
    raise SystemExit(main())
