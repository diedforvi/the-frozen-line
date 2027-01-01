#!/bin/bash
# Запуск из корня проекта. Любые запущенные сборки остаются на месте.
set -euo pipefail
engine="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
version="$(sed -n 's|^config/version="\([^"]*\)"$|\1|p' project.godot)"
name="${1:-$version}"
[[ "$name" =~ ^[[:alnum:]._-]+$ && "$name" != "." && "$name" != ".." ]] || exit 2
out="$PWD/builds/$name"
mkdir -p "$out/mac" "$out/windows" .cache/build-home
# В рабочей копии без служебных файлов Godot может увидеть предыдущий
# экспорт при импорте для второй платформы.
if [[ ! -e builds/.gdignore ]]; then touch builds/.gdignore; fi
app="$out/mac/Замёрзший поезд.app"
exe="$out/windows/FrozenLine.exe"
if [[ -e "$app" || -e "$exe" ]]; then
    echo "Каталог $name уже занят. Задайте другое имя сборки."
    exit 1
fi
export HOME="$PWD/.cache/build-home" CFFIXED_USER_HOME="$PWD/.cache/build-home"
"$engine" --headless --path . --import --audio-driver Dummy >".cache/$name-import.log" 2>&1
"$engine" --headless --path . --export-release "macOS" "$app" >".cache/$name-mac.log" 2>&1
bash scripts/sign_local.sh "$app"
"$engine" --headless --path . --export-release "Windows Desktop" "$exe" >".cache/$name-win.log" 2>&1
file "$app/Contents/MacOS/FrozenLine" "$exe"
du -sh "$app" "$exe"
for log in ".cache/$name-"{import,mac,win}.log; do
    if grep -E 'SCRIPT ERROR|^ERROR:' "$log" | head -10 | grep -q '.';then
        echo "Проверьте журнал $log"
        exit 1
    fi
done
python3 scripts/verify_release.py "$name"
echo "Готово · $out"
