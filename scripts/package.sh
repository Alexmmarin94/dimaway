#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/build.sh
app="$PWD/.build/DimAway.app"
lipo "$app/Contents/MacOS/DimAway" -verify_arch arm64
python3 -m venv .build/packager
python=.build/packager/bin/python
"$python" -m pip install --only-binary=:all: --require-hashes -r scripts/dmg-requirements.txt
# Store both pixel densities in one image with a 600 × 360 point canvas.
sips -s dpiWidth 72 -s dpiHeight 72 Resources/Installer/Sky.png --out .build/Sky.png
sips -s dpiWidth 144 -s dpiHeight 144 Resources/Installer/Sky@2x.png --out .build/Sky@2x.png
tiffutil -cathidpicheck .build/Sky.png .build/Sky@2x.png -out .build/Sky.tiff
"$python" scripts/dmg.py
hdiutil verify .build/DimAway.dmg
mount="$(mktemp -d "$PWD/.build/verify.XXXXXXXX")"
hdiutil attach -nobrowse -readonly -mountpoint "$mount" .build/DimAway.dmg
trap 'hdiutil detach "$mount"' EXIT
"$python" scripts/dmg.py "$mount"
codesign --verify --strict "$mount/DimAway.app"
test -x "$mount/DimAway.app/Contents/MacOS/DimAway"
test "$(readlink "$mount/Applications")" = /Applications
shasum -a 256 .build/DimAway.dmg
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
    swift scripts/preview.swift "$mount"
    # Smoke-test the mounted application in a fresh runner without darkening it.
    "$mount/DimAway.app/Contents/MacOS/DimAway" &
    pid=$!
    sleep 5
    kill -0 "$pid"
    kill -TERM "$pid"
    wait "$pid" || test "$?" = 143
fi
