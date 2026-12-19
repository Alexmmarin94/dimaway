#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ "$(uname -s)" != Darwin ]]; then
    echo "The application requires macOS 14+. Use swift test for the portable core." >&2
    exit 1
fi

swift build -c release --product DimAway
bin="$(swift build -c release --show-bin-path)"
app="$PWD/.build/DimAway.app"
icons="$PWD/.build/DimAway.iconset"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$icons"
cp Resources/Info.plist "$app/Contents/"
cp "$bin/DimAway" "$app/Contents/MacOS/"
cp LICENSE THIRD_PARTY_NOTICES.md "$app/Contents/Resources/"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" Resources/DimAway.png --out "$icons/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z "$double" "$double" Resources/DimAway.png --out "$icons/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/DimAway.icns"
plutil -lint "$app/Contents/Info.plist"
codesign --force --options runtime --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
if [[ "${1:-}" == --open ]]; then
    open "$app"
fi
