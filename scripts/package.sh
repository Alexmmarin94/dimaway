#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/.build/DimAway.app"
python=.build/packager/bin/python
if [[ "${1:-}" != --verify ]]; then
    bash scripts/build.sh
    lipo "$app/Contents/MacOS/DimAway" -verify_arch arm64
    python3 -m venv .build/packager
    "$python" -m pip install --only-binary=:all: --require-hashes -r scripts/dmg-requirements.txt
    # Store both pixel densities in one image with a 600 × 360 point canvas.
    sips -s dpiWidth 72 -s dpiHeight 72 Resources/Installer/Sky.png --out .build/Sky.png
    sips -s dpiWidth 144 -s dpiHeight 144 Resources/Installer/Sky@2x.png --out .build/Sky@2x.png
    tiffutil -cathidpicheck .build/Sky.png .build/Sky@2x.png -out .build/Sky.tiff
    if [[ "${1:-}" == --prepare ]]; then exit 0; fi
    bash scripts/sign-release.sh
fi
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
    # Emulate dragging the app to a writable folder before first launch.
    destination="$(mktemp -d "$RUNNER_TEMP/installed.XXXXXXXX")/DimAway.app"
    ditto "$mount/DimAway.app" "$destination"
    codesign --verify --strict "$destination"
    if [[ "${MAC_SIGNING:-}" == notarized ]]; then
        xcrun stapler validate "$destination"
        spctl --assess --type execute --verbose=4 "$destination"
    fi
    "$destination/Contents/MacOS/DimAway" &
    pid=$!
    sleep 5
    kill -0 "$pid"
    kill -TERM "$pid"
    wait "$pid" || test "$?" = 143
fi
