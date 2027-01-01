"""Подготовить на Mac отдельную прогулку по станциям из контрольных точек рейса."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from station_preview import preview_identity

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / ".cache"
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
SAMPLES = ("detour_crossing_076.sav", "detour_crossing_412.sav", "route_detour_test.sav")
ROUTES = ("railway.sav", "railway_002.sav", "railway_003.sav")
LAUNCH = """#!/bin/zsh
set -eu
cd "${0:A:h}"
export HOME="$PWD/Профиль"
export CFFIXED_USER_HOME="$HOME"
game="$PWD/../@NAME@/mac/Замёрзший поезд.app/Contents/MacOS/FrozenLine"
if [[ ! -x "$game" || ! -d "$HOME/Library/Application Support/@PROFILE@" ]]; then
    echo "Проверьте папку Профиль и соседнюю сборку @NAME@."
    exit 1
fi
echo "Маршруты · 01 — Сосновая, 02 — Горная, 03 — свободная прогулка."
echo "Карта станций открывается через M → Станции. Закройте игру через меню выхода."
if [[ "${1:-}" = --check ]]; then
    exec "$game" --verbose --no-focus --windowed --resolution 1280x720 --audio-driver Dummy --quit-after 90 -- --silent
fi
exec "$game"
"""
README = """Прогулка по станциям · Mac

Откройте «Прогулка.command». В первый раз нажмите «Продолжить» для свободной прогулки
или выберите сохранение в разделе «Маршруты». Для карты нажмите M → Станции.

01   Сосновая у № 066. Расчищено 76 вагонов.
02   Горная у № 353. Расчищено 412 вагонов. Впереди новые способы работы.
03   Сосновая у № 066. Доступны все восемь дворов. Восемь местных дел ждут решения.

Это отдельные копии контрольных точек. В журнале уже есть записи о пройденном.
Если хотите открыть историю с начала, запустите обычное приложение в папке @NAME@/mac
и выберите «Новая игра». Исходная версия 1.5.0 использует свой каталог.

Во время прогулки изменения сохраняются в папку «Профиль» рядом с командой.
Не закрывайте окно терминала до выхода из игры. Оставьте папку @NAME@ рядом с прогулкой.
После первого сохранения «Продолжить» открывает последний использованный маршрут.
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Папка отдельного тестового профиля с результатами end_to_end detour")
    parser.add_argument("--build", default="stations-play")
    parser.add_argument("--out", default="stations-walk")
    args = parser.parse_args()
    for name in (args.build, args.out):
        if not re.fullmatch(r"stations-[a-zA-Z0-9_-]+", name):
            parser.error("Нужны имена папок с префиксом stations-")
    target = ROOT / "builds" / args.out
    game_profile, _ = preview_identity(args.build)
    location = Path("Library/Application Support") / game_profile
    if target.exists() or target.is_symlink():
        parser.error("Папка прогулки занята. Задайте другое имя с помощью --out.")
    pack = ROOT / "builds" / args.build / "mac/Замёрзший поезд.app/Contents/Resources/FrozenLine.pck"
    if not pack.is_file():
        parser.error("Сначала соберите пробную версию.")
    sources = [(args.source / file).resolve(strict=True) for file in SAMPLES]
    if not all(CACHE in src.parents and src.is_file() for src in sources):
        parser.error("Используйте контрольные точки тестового профиля внутри .cache.")
    (CACHE / "station_walk").mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=CACHE / "station_walk") as temp:
        home = Path(temp)
        profile = home / location
        folder = profile / "input"
        folder.mkdir(parents=True)
        for file in sources:
            shutil.copyfile(file, folder / file.name)
        env = dict(os.environ, HOME=str(home), CFFIXED_USER_HOME=str(home))
        test = ROOT / "tests/halt_samples.gd"
        for mode in ("make", "verify"):
            subprocess.run([GODOT, "--headless", "--audio-driver", "Dummy", "--fixed-fps", "60",
                            "--main-pack", pack, "--script", test, "--", mode], env=env, cwd=home, check=True)
        package = home / args.out
        out = package / "Профиль" / location
        out.mkdir(parents=True)
        stamp = int((profile / ROUTES[-1]).stat().st_mtime)
        for i, name in enumerate(ROUTES):
            dest = out / name
            shutil.copyfile(profile / name, dest)
            os.utime(dest, (stamp + i - 2, stamp + i - 2))
        # В обычном режиме при закрытии игра меняет открытый маршрут.
        # Проверяем «Продолжить» и запись в отдельной копии комплекта.
        isolated = home / "ordinary"
        probe = isolated / location
        shutil.copytree(out, probe)
        (probe / "sample_copy").touch()
        env.update(HOME=str(isolated), CFFIXED_USER_HOME=str(isolated))
        for mode in ("continue", "reopen"):
            result = subprocess.run([GODOT, "--headless", "--audio-driver", "Dummy", "--max-fps", "60",
                                     "--main-pack", pack, "--script", test, "--", mode], env=env, cwd=isolated,
                                    timeout=90, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            print(result.stdout, end="")
            result.check_returncode()
            if "HALT_CONTINUE" not in result.stdout or "errors=0" not in result.stdout or "ERROR:" in result.stdout:
                raise SystemExit("Не прошла проверка продолжения прогулки.")
        changed = [name for name in ROUTES if (out / name).read_bytes() != (probe / name).read_bytes()]
        if changed != [ROUTES[-1]]:
            raise SystemExit("Ожидалась запись только в маршрут 03.")
        command = package / "Прогулка.command"
        command.write_text(LAUNCH.replace("@NAME@", args.build).replace("@PROFILE@", game_profile), encoding="utf-8")
        command.chmod(0o755)
        (package / "Как играть.txt").write_text(README.replace("@NAME@", args.build), encoding="utf-8")
        if target.exists() or target.is_symlink():
            raise SystemExit("За время проверки каталог был занят.")
        package.rename(target)
    print("Откройте", target / command.name)


if __name__ == "__main__":
    main()
