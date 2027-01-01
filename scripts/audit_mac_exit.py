"""Проверка двух способов закрыть поставляемую локальную сборку станций на Mac."""
import argparse
from contextlib import contextmanager
import errno
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import threading
import time

from station_preview import preview_identity

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / ".cache/audit_exits"
REQUEST = """
import Foundation
import AppKit

let args = CommandLine.arguments
guard args.count == 4, let pid = Int32(args[1]), pid > 1,
      let app = NSRunningApplication(processIdentifier: pid),
      app.bundleIdentifier == args[3], let exe = app.executableURL else { exit(2) }
let expected = URL(fileURLWithPath: args[2]).resolvingSymlinksInPath().standardizedFileURL
let actual = exe.resolvingSymlinksInPath().standardizedFileURL
guard actual.path.precomposedStringWithCanonicalMapping == expected.path.precomposedStringWithCanonicalMapping
    else { exit(3) }
exit(app.terminate() ? 0 : 4)
"""


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def inspect_bundle(name, work):
    folder = ROOT / "builds" / name
    archive = folder / f"FrozenLine-{name}-macOS.zip"
    lines = (folder / "SHA256SUMS.txt").read_text().splitlines()
    expected = [s.split()[0].lower() for s in lines if s.split()[1:] == [archive.name]]
    sha = digest(archive)
    if expected != [sha]:
        raise SystemExit("Контрольная сумма архива расходится с ведомостью.")
    unpack = work / "archive"
    subprocess.run(["/usr/bin/ditto", "-x", "-k", archive, unpack], check=True)
    apps = list(unpack.glob("*/*.app"))
    if len(apps) != 1 or apps[0].is_symlink():
        raise SystemExit("Нужен локальный комплект с одним приложением.")
    app = apps[0]
    subprocess.run(["/usr/bin/codesign", "--verify", "--deep", "--strict", app], check=True)
    contents = app / "Contents"
    profile, identifier = preview_identity(name)
    if plistlib.loads((contents / "Info.plist").read_bytes())["CFBundleIdentifier"] != identifier:
        raise SystemExit("Приложение относится к другому профилю.")
    for file in ("MacOS/FrozenLine", "Resources/FrozenLine.pck", "Info.plist"):
        if (contents / file).resolve().parent not in (contents, contents/"MacOS", contents/"Resources"):
            raise SystemExit("Неожиданный путь внутри архива.")
        if digest(contents / file) != digest(folder / "mac/Замёрзший поезд.app/Contents" / file):
            raise SystemExit("Содержимое архива отличается от локального приложения.")
    return contents / "MacOS/FrozenLine", profile, identifier, sha


@contextmanager
def capture_output(log, live):
    with log.open("xb", buffering=0) as output:
        if not live:
            yield output
            return
        # Вывод шаблона release в файл откладывает короткие строки FPS
        # до заполнения буфера. В терминал каждая строка приходит сразу.
        reader, writer = os.openpty()

        def drain():
            while True:
                try:
                    chunk = os.read(reader, 4096)
                except OSError as exc:
                    if exc.errno == errno.EIO:
                        return
                    raise
                if not chunk:
                    return
                output.write(chunk)

        worker = threading.Thread(target=drain, daemon=True)
        worker.start()
        try:
            yield writer
        finally:
            os.close(writer)
            worker.join(timeout=3)
            os.close(reader)


def probe(binary, profile, identifier, work, method, index, repeat, wait_frames):
    place = work / (method + "_%02d" % index)
    home = place / "home"
    home.mkdir(parents=True, exist_ok=repeat)
    app_data = home / "Library/Application Support" / profile
    if app_data.exists() != repeat:
        raise RuntimeError("Нарушена пара первого и второго запуска.")
    log = place / ("repeat.log" if repeat else "start.log")
    env = dict(os.environ, HOME=str(home), CFFIXED_USER_HOME=str(home))
    args = [binary, "--windowed", "--resolution", "1280x720", "--no-focus", "--position", "3520,2420",
            "--audio-driver", "Dummy", "--verbose"]
    # Лимит кадров воспроизводит исходный выход без --fixed-fps.
    args += ["--quit-after", "180"] if method == "frames" else ["--max-fps", "60"]
    if wait_frames:
        args.append("--print-fps")
    row = dict(method=method, pair=index, repeat=repeat, request_seconds=None,
               sender_seconds=None, after_request_seconds=None, sampled=False, slow=False)
    start = time.monotonic()
    with capture_output(log, wait_frames) as stream:
        child = subprocess.Popen(args, cwd=place, stdout=stream, stderr=subprocess.STDOUT, env=env)
        stamp = None
        try:
            # Новый процесс в двух пробах одной пары видит один тестовый профиль.
            deadline = start + 75
            while child.poll() is None and time.monotonic() < deadline:
                if "res://story/crossing/halo.gdshader" in log.read_text(errors="replace"):
                    break
                time.sleep(.1)
            row["resources_seconds"] = round(time.monotonic() - start, 3)
            if wait_frames:
                # В журнале ресурсы меню появляются раньше первых кадров.
                # Отличаем раннюю команду выхода от работы уже открытого меню.
                samples = []
                row["fps_samples"] = samples
                while child.poll() is None and time.monotonic() < deadline:
                    entries = re.findall(r"FPS:\s*([0-9.]+)", log.read_text(errors="replace"))
                    for entry in entries[len(samples):]:
                        samples.append([round(time.monotonic() - start, 3), float(entry)])
                    if len(samples) >= 2 and samples[-1][1] > 1:
                        break
                    time.sleep(.05)
                if method == "system" and (len(samples) < 2 or samples[-1][1] <= 1):
                    raise RuntimeError("В журнале нет двух отсчётов частоты кадров.")
            if method == "system":
                if child.poll() is not None or time.monotonic() >= deadline:
                    raise RuntimeError("Титул не открылся до запроса закрытия.")
                if not wait_frames:
                    time.sleep(3.2)
                if child.poll() is not None:
                    raise RuntimeError("Процесс завершился до запроса.")
                stamp = time.monotonic()
                # Только дочерний процесс, с проверкой его адреса и идентификатора.
                subprocess.run([work / "request", str(child.pid), binary, identifier], check=True, timeout=15)
                sent = time.monotonic()
                row["sender_seconds"] = round(sent - stamp, 3)
            try:
                # Первая пауза определяет момент сбора стека. Во время
                # автоматического выхода в неё попадает и показ 180 кадров.
                child.wait(timeout=2 if method == "system" else 10)
            except subprocess.TimeoutExpired:
                if child.poll() is None:
                    row["slow"] = True
                    trace = log.with_suffix(".sample")
                    try:
                        subprocess.run(["/usr/bin/sample", str(child.pid), "1", "5", "-file", trace],
                                       check=False, timeout=10, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    except subprocess.TimeoutExpired:
                        pass
                    row["sampled"] = trace.is_file() and trace.stat().st_size > 0
                    try:
                        child.wait(timeout=30 if method == "system" else 50)
                    except subprocess.TimeoutExpired:
                        row["timeout"] = True
            end = time.monotonic()
            if stamp is not None:
                row["request_seconds"] = round(end - stamp, 3)
                row["after_request_seconds"] = round(end - sent, 3)
            row["process_seconds"] = round(end - start, 3)
        finally:
            if child.poll() is None:
                child.terminate()
                try:
                    child.wait(timeout=8)
                except subprocess.TimeoutExpired:
                    child.kill()
                    child.wait(timeout=8)
            row["exit"] = child.returncode
    text = log.read_text(errors="replace")
    row["profile_created"] = app_data.is_dir()
    row["rendered"] = "Forward Mobile" in text and "Metal" in text and "res://main.gdc" in text
    row["mixer_loaded"] = "audio/station.mp3" in text and "audio/railbed.res" in text
    row["diagnostics"] = sum(1 for line in text.splitlines() if "ERROR:" in line or "WARNING:" in line)
    row["ok"] = (row["exit"] == 0 and not row["diagnostics"] and not row.get("timeout", False)
                 and row["profile_created"] and row["rendered"] and row["mixer_loaded"])
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("build")
    parser.add_argument("run_id")
    parser.add_argument("--system-pairs", type=int, default=6)
    parser.add_argument("--frame-pairs", type=int, default=8)
    parser.add_argument("--wait-frames", action="store_true", help="Дождаться двух отсчётов FPS перед системным запросом")
    parser.add_argument("--frames-first", action="store_true", help="После распаковки начать с автоматического выхода")
    args = parser.parse_args()
    if sys.platform != "darwin" or not re.fullmatch(r"stations-[a-zA-Z0-9_-]+", args.build):
        parser.error("Нужен локальный комплект станций на Mac.")
    if not re.fullmatch(r"[a-zA-Z0-9_-]+", args.run_id) or min(args.system_pairs, args.frame_pairs) < 1:
        parser.error("Укажите новое имя прогона и хотя бы одну пару каждого вида.")
    work = OUT / args.run_id
    work.mkdir(parents=True, exist_ok=False)
    binary, profile, identifier, sha = inspect_bundle(args.build, work)
    source = work / "request.swift"
    source.write_text(REQUEST)
    subprocess.run(["/usr/bin/swiftc", "-module-cache-path", str(work / "modules"),
                    source, "-o", work / "request"], check=True, cwd=work)
    results = dict(build=args.build, archive_sha256=sha, profile=profile, wait_frames=args.wait_frames, runs=[])
    order = [("system", args.system_pairs), ("frames", args.frame_pairs)]
    if args.frames_first:
        order.reverse()
    for method, pairs in order:
        for i in range(1, pairs + 1):
            for repeat in (False, True):
                row = probe(binary, profile, identifier, work, method, i, repeat, args.wait_frames)
                results["runs"].append(row)
                (work / "results.json").write_text(json.dumps(results, ensure_ascii=False, indent=2) + "\n")
                kind = "системный запрос" if method == "system" else "лимит кадров"
                print(kind, i, "повторно" if repeat else "впервые", row["exit"],
                      row["request_seconds"], row["process_seconds"], row["ok"],
                      "с задержкой" if row["slow"] else "", flush=True)
                if not row["ok"]:
                    raise SystemExit(f"Проверьте журнал и стек в {work}")


if __name__ == "__main__":
    main()
