#!/bin/bash
# Called after compiling and installing the pinned DMG build tools.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/.build/DimAway.app"
image="$PWD/.build/DimAway.dmg"
mode=adhoc

# These names match the other desktop project's GitHub Actions settings.
# Fail on partial credentials. Do not silently downgrade an official build.
if [[ -n "${CSC_LINK:-}${CSC_KEY_PASSWORD:-}${APPLE_ID:-}${APPLE_APP_SPECIFIC_PASSWORD:-}${APPLE_TEAM_ID:-}" ]]; then
    : "${CSC_LINK:?Missing base64 Developer ID Application .p12}"
    : "${CSC_KEY_PASSWORD:?Missing certificate password}"
    : "${APPLE_ID:?Missing Apple Account}"
    : "${APPLE_APP_SPECIFIC_PASSWORD:?Missing app-specific password}"
    : "${APPLE_TEAM_ID:?Missing Apple developer team}"
    mode=notarized
fi
if [[ "${1:-}" == --check-config ]]; then
    echo "$mode"
    exit 0
fi

if [[ "$mode" == notarized ]]; then
    # Keep secrets out of the environment of the image builder and app.
    export -n CSC_LINK CSC_KEY_PASSWORD APPLE_ID APPLE_APP_SPECIFIC_PASSWORD APPLE_TEAM_ID
    scratch="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/dimaway-sign.XXXXXXXX")"
    keychain="$scratch/signing.keychain-db"
    cleanup_signing() {
        security delete-keychain "$keychain" >/dev/null 2>&1 || true
        rm -rf -- "$scratch"
    }
    trap cleanup_signing EXIT
    password="$(openssl rand -hex 32)"
    printf '%s' "$CSC_LINK" | base64 -D > "$scratch/identity.p12"
    security create-keychain -p "$password" "$keychain"
    security set-keychain-settings -lut 3600 "$keychain"
    security unlock-keychain -p "$password" "$keychain"
    security import "$scratch/identity.p12" -k "$keychain" -P "$CSC_KEY_PASSWORD" -T /usr/bin/codesign
    security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" >/dev/null
    identity="$(security find-identity -v -p codesigning "$keychain" |
        awk -v team="($APPLE_TEAM_ID)" '/"Developer ID Application: / && index($0,team) { print $2 }')"
    [[ "$identity" =~ ^[A-Fa-f0-9]{40}$ ]] || { echo "Expected one Developer ID Application identity for this team." >&2; exit 1; }

    submit_and_staple() {
        xcrun notarytool submit "$1" --apple-id "$APPLE_ID" --password "$APPLE_APP_SPECIFIC_PASSWORD" \
            --team-id "$APPLE_TEAM_ID" --wait --output-format json > "$scratch/result.json"
        if [[ "$(plutil -extract status raw -o - "$scratch/result.json")" != Accepted ]]; then
            echo "Apple did not accept the submission." >&2
            plutil -extract id raw -o - "$scratch/result.json" >&2
            exit 1
        fi
        xcrun stapler staple "$2"
        xcrun stapler validate "$2"
    }

    codesign --force --keychain "$keychain" --sign "$identity" --timestamp --options runtime "$app"
    codesign --verify --strict "$app"
    ditto -c -k --keepParent "$app" "$scratch/DimAway.zip"
    submit_and_staple "$scratch/DimAway.zip" "$app"
fi

codesign --verify --strict "$app"
.build/packager/bin/python scripts/dmg.py
if [[ "$mode" == notarized ]]; then
    codesign --force --keychain "$keychain" --timestamp --sign "$identity" "$image"
    submit_and_staple "$image" "$image"
    spctl --assess --type open --context context:primary-signature --verbose=4 "$image"
    codesign --verify --strict "$image"
fi
# Only Developer ID releases sign the outer DMG. An ad hoc image
# signature can trigger a separate Gatekeeper block before Finder opens.
# Create the ZIP after any app stapling, with the same app as the DMG.
ditto -c -k --keepParent "$app" .build/DimAway.zip
echo "Mac signing status: $mode"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    echo "signing=$mode" >> "$GITHUB_OUTPUT"
fi
