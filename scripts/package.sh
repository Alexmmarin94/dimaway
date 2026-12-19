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
    swift scripts/preview.swift --prepare
    tiffutil -cathidpicheck .build/Guide.tiff .build/Guide@2x.tiff -out .build/Installer.tif
    if [[ "${1:-}" == --prepare ]]; then exit 0; fi
    bash scripts/sign-release.sh
fi
hdiutil verify .build/DimAway.dmg
# Check the final container separately from its signed contents.
case "${MAC_SIGNING:-$(bash scripts/sign-release.sh --check-config)}" in
    adhoc)
        if LC_ALL=C codesign --display .build/DimAway.dmg 2>/dev/null; then
            echo "Unexpected outer signature on the local DMG" >&2
            exit 1
        fi
        echo "Verified local DMG has no outer signature."
        ;;
    notarized) codesign --verify --strict .build/DimAway.dmg ;;
    *) echo "Unexpected signing configuration" >&2; exit 1 ;;
esac
if [[ "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]; then
    # Recreate the old background path on a separate disk during verification.
    legacy="$(mktemp -d "$RUNNER_TEMP/legacy.XXXXXXXX")"
    sips -s format tiff Resources/Installer/Sky.png --out "$legacy/.background.tiff" >/dev/null
    hdiutil create -quiet -volname DimAway -fs HFS+ -srcfolder "$legacy" .build/legacy.dmg
    hdiutil attach -nobrowse -readonly .build/legacy.dmg
    mount="/Volumes/DimAway $(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
    hdiutil attach -nobrowse -readonly .build/DimAway.dmg
    trap 'hdiutil detach "$mount"; hdiutil detach /Volumes/DimAway' EXIT
    test -f /Volumes/DimAway/.background.tiff
else
    mount="$(mktemp -d "$PWD/.build/verify.XXXXXXXX")"
    hdiutil attach -nobrowse -readonly -mountpoint "$mount" .build/DimAway.dmg
    trap 'hdiutil detach "$mount"' EXIT
fi
"$python" scripts/dmg.py "$mount"
codesign --verify --strict "$mount/DimAway.app"
test -x "$mount/DimAway.app/Contents/MacOS/DimAway"
test "$(readlink "$mount/Applications")" = /Applications
unpacked="$(mktemp -d "$PWD/.build/unpacked.XXXXXXXX")"
ditto -x -k .build/DimAway.zip "$unpacked"
codesign --verify --strict "$unpacked/DimAway.app"
diff -qr "$mount/DimAway.app" "$unpacked/DimAway.app"
echo "Verified identical app contents in ZIP and DMG."
shasum -a 256 .build/DimAway.dmg .build/DimAway.zip
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
    swift scripts/preview.swift "$mount"
    # On a disposable hosted Mac only, verify the mounted link launches
    # System Settings. Never interact with controls or grant permissions.
    if [[ "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]; then
        swift scripts/check-finder.swift "$mount"
        open "$mount/Privacy.inetloc"
        swift -e 'import AppKit
            for _ in 1...30 {
                if !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences").isEmpty {
                    print("Privacy shortcut opened System Settings.")
                    exit(0)
                }
                Thread.sleep(forTimeInterval: 0.3)
            }
            exit(1)'
    fi
    # Emulate dragging the app to a writable folder before first launch.
    destination="$(mktemp -d "$RUNNER_TEMP/installed.XXXXXXXX")/DimAway.app"
    ditto "$mount/DimAway.app" "$destination"
    check_launch() {
        local destination="$1"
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
    }
    check_launch "$destination"
    check_launch "$unpacked/DimAway.app"
    echo "Launched both installed copies successfully."
fi
