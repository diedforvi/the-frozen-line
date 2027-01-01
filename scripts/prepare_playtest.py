"""Подготовить 24 позиции слепого плейтеста из одного реального сохранения на Mac."""
import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from station_preview import preview_identity

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / ".cache"
WORK = CACHE / "audit_player/pilot"
MATRIX = ROOT / "docs/audit-playtest/starts.csv"
SOURCE = CACHE / "haltyard/qa_outbound/Library/Application Support/FrozenLine/detour_crossing_412.sav"
COMMAND = "Начать визит.command"

LAUNCH = r"""#!/bin/zsh -f
set -eu
umask 077
base=${0:A:h}
build="$base/../@BUILD@/mac/Замёрзший поезд.app/Contents/MacOS/FrozenLine"
data_dir="Library/Application Support/@PROFILE@"
mode=resume
case ${1:-} in
    --new) mode=new; shift ;;
    --check) mode=check; shift ;;
esac
if (( $# == 0 )); then
    print -n 'Код участника (P01–P08): '
    IFS= read -r participant
    print -n 'Номер позиции (1–3): '
    IFS= read -r slot
elif (( $# == 2 )); then
    participant=$1
    slot=$2
else
    print -u2 'Укажите код и позицию, например P01 1. Доступны режимы --new и --check.'
    exit 2
fi
participant=${(U)participant}
if [[ "$participant" != P0[1-8] || "$slot" != [1-3] ]]; then
    print -u2 'Нужны код от P01 до P08 и номер от 1 до 3.'
    exit 2
fi
sample="$base/Образцы/$participant/$slot.sav"
if [[ ! -x "$build" || ! -s "$sample" ]]; then
    print -u2 'Проверьте папку «Образцы» и соседнюю папку сборки @BUILD@.'
    exit 1
fi

stage=''
trap 'if [[ -n "$stage" ]]; then /bin/rm -rf -- "$stage"; fi' EXIT
if [[ "$mode" == check ]]; then
    /bin/mkdir -p "$base/.проверки"
    stage=$(/usr/bin/mktemp -d "$base/.проверки/$participant-$slot.XXXXXXXX")
    game_home=$stage
    /bin/mkdir -p "$game_home/$data_dir"
    /bin/cp "$sample" "$game_home/$data_dir/railway.sav"
    /bin/chmod u+rw "$game_home/$data_dir/railway.sav"
    cd "$game_home"
    /usr/bin/env HOME="$game_home" CFFIXED_USER_HOME="$game_home" "$build" --windowed --no-focus --resolution 960x540 --audio-driver Dummy --quit-after 90 -- --silent
    exit $?
fi

slot_dir="$base/Профили/$participant/$slot"
/bin/mkdir -p "$slot_dir"
: >> "$slot_dir/.lock"
zmodload zsh/system
if ! zsystem flock -t 0 -f lock_fd -e "$slot_dir/.lock"; then
    print -u2 'Эта позиция уже открыта. Завершите игру перед повторным запуском.'
    exit 1
fi

newest=0
for attempt in "$slot_dir"/<1->(N/); do
    number=${attempt:t}
    if (( 10#$number > newest )); then
        newest=$(( 10#$number ))
    fi
done
if [[ "$mode" == new ]] || (( newest == 0 )); then
    newest=$((newest + 1))
    printf -v label '%03d' "$newest"
    game_home="$slot_dir/$label"
    if [[ -e "$game_home" || -L "$game_home" ]]; then
        print -u2 'Папка новой попытки занята.'
        exit 1
    fi
    stage=$(/usr/bin/mktemp -d "$slot_dir/.подготовка.XXXXXXXX")
    /bin/mkdir -p "$stage/$data_dir"
    /bin/cp "$sample" "$stage/$data_dir/railway.sav"
    /bin/chmod u+rw "$stage/$data_dir/railway.sav"
    /bin/mv "$stage" "$game_home"
    stage=''
else
    printf -v label '%03d' "$newest"
    game_home="$slot_dir/$label"
    if [[ ! -s "$game_home/$data_dir/railway.sav" && ! -s "$game_home/$data_dir/railway.sav.bak" ]]; then
        print -u2 'Сохранение недоступно. Для отдельной попытки откройте с --new.'
        exit 1
    fi
fi
print "Участник $participant · позиция $slot · попытка $label. В игре выберите «Продолжить»."
cd "$game_home"
exec /usr/bin/env HOME="$game_home" CFFIXED_USER_HOME="$game_home" "$build"
"""
GUIDE = """Закрытый тест станций · Mac

Оставьте эту папку рядом с папкой @BUILD@. Откройте «Начать визит.command»,
введите код участника P01–P08 и номер позиции 1–3. В игре выберите «Продолжить».
Начните отсчёт после появления управления. При первом визите не показывайте
участнику таблицу стартов и журнал ведущего. Таблица, пустой бланк визитов
и нейтральная карточка участника находятся в папке «Материалы ведущего».

Посещения каждого человека и каждой позиции сохраняются в отдельной папке.
После закрытия игры тот же код и номер продолжают последнюю попытку.
В Терминале можно запустить команду с аргументами:
  "./Начать визит.command" P01 1            продолжить
  "./Начать визит.command" --new P01 1      начать заново на отдельной копии
  "./Начать визит.command" --check P01 1    коротко проверить окно на временной копии

Все образцы содержат один и тот же пройденный рейс. Журнал уже содержит
записи об этом пути. Для проверки первого знакомства с историей нужна новая игра.
"""


def digest(path):
    checksum = hashlib.sha256()
    with path.open("rb") as file:
        for chunk in iter(lambda: file.read(1024 * 1024), b""):
            checksum.update(chunk)
    return checksum.hexdigest()


def read_matrix():
    with MATRIX.open(encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    expected = {(f"P{i:02}", str(n)) for i in range(1, 9) for n in range(1, 4)}
    keys = {(r["participant"], r["slot"]) for r in rows}
    if keys != expected or len(rows) != len(expected):
        raise SystemExit("Матрица должна содержать 24 разные пары кода и позиции.")
    for row in rows:
        if row["light"] not in ("day", "night") or row["role"] not in ("explore", "work"):
            raise SystemExit("Проверьте время суток и роль в матрице.")
    return rows


def run_game(binary, pack, home, mode):
    args = [binary, "--audio-driver", "Dummy"]
    if mode == "window":
        args += ["--windowed", "--no-focus", "--resolution", "960x540", "--max-fps", "60"]
    else:
        args += ["--headless", "--fixed-fps", "60"]
    args += ["--main-pack", pack, "--script", ROOT / "tests/pilot_starts.gd", "--", mode]
    env = dict(os.environ, HOME=str(home), CFFIXED_USER_HOME=str(home))
    result = subprocess.run(args, cwd=home, env=env, text=True, timeout=600,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    (home / (mode + ".log")).write_text(result.stdout, encoding="utf-8")
    print(result.stdout, end="", flush=True)
    if result.returncode or not re.search(rf"^PILOT {mode} .*errors=0$", result.stdout, re.M) or "ERROR:" in result.stdout:
        raise SystemExit(f"Проверка {mode} не прошла. Журнал в {home}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="stations-audit-2")
    parser.add_argument("--out", default="stations-pilot-2")
    parser.add_argument("--source", type=Path, default=SOURCE)
    parser.add_argument("--trial", action="store_true", help="Разместить комплект внутри .cache для пробного запуска")
    args = parser.parse_args()
    for name in (args.build, args.out):
        if not re.fullmatch(r"stations-[a-zA-Z0-9_-]+", name):
            parser.error("Нужны имена папок с префиксом stations-.")
    if args.build == args.out:
        parser.error("Папка стартов должна быть отдельной от сборки.")
    source = args.source.resolve(strict=True)
    if CACHE not in source.parents or not source.is_file():
        parser.error("Контрольная точка должна находиться в .cache.")
    build = ROOT / "builds" / args.build
    pack = build / "mac/Замёрзший поезд.app/Contents/Resources/FrozenLine.pck"
    if not pack.is_file():
        parser.error("Не найден локальный пакет игры.")
    binary = os.environ.get("GODOT") or "/Applications/Godot.app/Contents/MacOS/Godot"
    identity, _ = preview_identity(args.build)
    location = Path("Library/Application Support") / identity
    WORK.mkdir(exist_ok=True, parents=True)
    parent = WORK / "пробные-комплекты" if args.trial else build.parent
    parent.mkdir(exist_ok=True)
    target = parent / args.out
    if os.path.lexists(target):
        parser.error("Папка назначения занята. Задайте другое имя с помощью --out.")
    if args.trial:
        neighbor = parent / args.build
        if not os.path.lexists(neighbor):
            neighbor.symlink_to(build, target_is_directory=True)
        if neighbor.resolve() != build.resolve():
            parser.error("Папка соседней сборки занята.")

    rows = read_matrix()
    src_hash, build_hash = digest(source), digest(pack)
    work = Path(tempfile.mkdtemp(prefix="подготовка-", dir=WORK))
    home = work / "генерация"
    profile = home / location
    profile.mkdir(parents=True)
    shutil.copyfile(source, profile / "source.sav")
    shutil.copyfile(MATRIX, profile / "starts.csv")
    print("Контрольные журналы:", work, flush=True)
    for mode in ("make", "verify"):
        run_game(binary, pack, home, mode)

    stage = work / "комплект"
    stage.mkdir()
    manifest = {"build": args.build, "profile": identity, "pack_sha256": build_hash, "source_sha256": src_hash,
                "matrix_sha256": digest(MATRIX), "samples": {}}
    for row in rows:
        code, slot = row["participant"], row["slot"]
        sample = stage / "Образцы" / code / (slot + ".sav")
        sample.parent.mkdir(exist_ok=True, parents=True)
        shutil.copyfile(profile / f"{code}-{slot}.sav", sample)
        manifest["samples"][f"{code}-{slot}"] = digest(sample)
    # Карта и выход через основное меню в обычном режиме. Вторая загрузка
    # открывает ту запись, которую сделала сама игра при первом выходе.
    for row in (rows[0], next(r for r in rows if r["station"] == "500" and r["light"] == "night")):
        code, slot = row["participant"], row["slot"]
        sample = stage / "Образцы" / code / (slot + ".sav")
        probe_home = work / ("окно-" + code + "-" + slot)
        probe = probe_home / location
        probe.mkdir(parents=True)
        shutil.copyfile(sample, probe / "railway.sav")
        shutil.copyfile(source, probe / "source.sav")
        with (probe / "starts.csv").open("w", encoding="utf-8", newline="") as file:
            writer = csv.DictWriter(file, fieldnames=row.keys())
            writer.writeheader()
            writer.writerow(row)
        for mode in ("window", "reopen"):
            run_game(binary, pack, probe_home, mode)
        if digest(sample) != manifest["samples"][code + "-" + slot] or digest(probe / "railway.sav") == digest(sample):
            raise SystemExit("Ожидалась запись только в профиль оконной проверки.")
    if digest(source) != src_hash or digest(pack) != build_hash:
        raise SystemExit("Исходный маршрут или пакет изменились во время проверки.")
    kit = stage / "Материалы ведущего"
    kit.mkdir()
    for name in ("starts.csv", "visits.csv", "participant.md"):
        shutil.copyfile(MATRIX.parent / name, kit / name)
    (stage / "Контрольные суммы.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    (stage / "Ведущему.txt").write_text(GUIDE.replace("@BUILD@", args.build), encoding="utf-8")
    launcher = stage / COMMAND
    launcher.write_text(LAUNCH.replace("@BUILD@", args.build).replace("@PROFILE@", identity), encoding="utf-8")
    launcher.chmod(0o755)
    # Исключительно новая папка. Команду показываем только после всех образцов.
    target.mkdir()
    for item in stage.iterdir():
        if item != launcher:
            shutil.move(str(item), target)
    shutil.move(str(launcher), target)
    print("24 позиции готовы.", target / COMMAND)


if __name__ == "__main__":
    main()
