"""Локальная сборка станций с отдельной папкой партий и настроек."""
from pathlib import Path
import argparse
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / ".cache"


def preview_identity(name):
    """Два независимых канала для сравнения на одном компьютере."""
    if name == "stations-audit" or name.startswith("stations-audit-"):
        return "FrozenLine-Audit", "org.frozenline.polar.audit"
    return "FrozenLine-Stations", "org.frozenline.polar.stations"


def replace_one(path, source, target):
    text = path.read_text(encoding="utf-8")
    if text.count(source) != 1:
        raise SystemExit(f"Проверьте параметр {source} в {path.name}")
    path.write_text(text.replace(source, target), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("name", nargs="?", default="stations-play")
    name = parser.parse_args().name
    if not re.fullmatch(r"stations-[a-zA-Z0-9_-]+", name):
        parser.error("Укажите имя с префиксом stations-")
    target = ROOT / "builds" / name
    profile, identifier = preview_identity(name)
    if target.exists() or target.is_symlink():
        parser.error("Каталог уже занят. Задайте другое имя сборки.")
    CACHE.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="station-preview-", dir=CACHE) as scratch:
        stage = Path(scratch)
        ignore = shutil.ignore_patterns(".git", ".cache", ".godot", ".DS_Store", "*.sav*", "*.log",
                                       "tests", "tools", "*.md", "__pycache__", "preferences*.cfg")
        for folder in "audio core fleet hands ice landmarks station story train ui works world".split():
            shutil.copytree(ROOT / folder, stage / folder, ignore=ignore)
        for file in ("main.gd", "main.gd.uid", "main.tscn", "project.godot", "export_presets.cfg",
                     "scripts/build.sh", "scripts/sign_local.sh", "scripts/verify_release.py",
                     ".cache/templates/macos.zip", ".cache/templates/windows_release_x86_64.exe"):
            output = stage / file
            output.parent.mkdir(exist_ok=True, parents=True)
            shutil.copy2(ROOT / file, output)
        replace_one(stage / "project.godot", 'config/custom_user_dir_name="FrozenLine"',
                    f'config/custom_user_dir_name="{profile}"')
        replace_one(stage / "export_presets.cfg", 'application/bundle_identifier="org.frozenline.polar"',
                    f'application/bundle_identifier="{identifier}"')
        try:
            subprocess.run(["bash", "scripts/build.sh", name], cwd=stage, check=True)
        finally:
            for log in (stage / ".cache").glob(f"{name}-*.log"):
                shutil.copyfile(log, CACHE / log.name)
        target.parent.mkdir(exist_ok=True)
        if target.exists() or target.is_symlink():
            raise SystemExit("За время экспорта каталог был занят.")
        (stage / "builds" / name).rename(target)
        shutil.copyfile(stage / ".cache" / (name + "-contents.json"), CACHE / (name + "-contents.json"))
    print(f"Папка игры {target}\nПрофиль {profile}")


if __name__ == "__main__":
    main()
