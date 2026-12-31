#!/bin/bash
set -euo pipefail
app="${1:-builds/1.2.3/mac/Замёрзший поезд.app}"
base="$app/Contents"
# Латиница нужна только внутри пакета. В Finder остаётся русское имя.
if [[ -f "$base/MacOS/Замёрзший поезд" ]]; then
    mv "$base/MacOS/Замёрзший поезд" "$base/MacOS/FrozenLine"
    mv "$base/Resources/Замёрзший поезд.pck" "$base/Resources/FrozenLine.pck"
    plutil -replace CFBundleExecutable -string FrozenLine "$base/Info.plist"
fi
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --verbose=2 "$app"
