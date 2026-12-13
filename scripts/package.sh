#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/build.sh
app="$PWD/.build/DimAway.app"
lipo "$app/Contents/MacOS/DimAway" -verify_arch arm64
stage="$(mktemp -d "$PWD/.build/dmg.XXXXXXXX")"
ditto "$app" "$stage/DimAway.app"
ln -s /Applications "$stage/Applications"
hdiutil create -ov -format UDZO -volname DimAway -srcfolder "$stage" .build/DimAway.dmg
hdiutil verify .build/DimAway.dmg
mount="$(mktemp -d "$PWD/.build/verify.XXXXXXXX")"
hdiutil attach -nobrowse -readonly -mountpoint "$mount" .build/DimAway.dmg
trap 'hdiutil detach "$mount"' EXIT
codesign --verify --strict "$mount/DimAway.app"
test -x "$mount/DimAway.app/Contents/MacOS/DimAway"
test "$(readlink "$mount/Applications")" = /Applications
shasum -a 256 .build/DimAway.dmg
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
    # Smoke-test the mounted application in a fresh runner without darkening it.
    "$mount/DimAway.app/Contents/MacOS/DimAway" &
    pid=$!
    sleep 5
    kill -0 "$pid"
    kill -TERM "$pid"
    wait "$pid" || test "$?" = 143
fi
