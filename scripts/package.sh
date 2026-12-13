#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/build.sh
app="$PWD/.build/DimAway.app"
lipo -verify_arch arm64 "$app/Contents/MacOS/DimAway"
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
