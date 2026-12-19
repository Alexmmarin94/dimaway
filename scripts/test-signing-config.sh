#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Exercise the release decision without real keys, a keychain or a network call.
fields=(CSC_LINK CSC_KEY_PASSWORD APPLE_ID APPLE_APP_SPECIFIC_PASSWORD APPLE_TEAM_ID)
unset "${fields[@]}"
[[ "$(bash scripts/sign-release.sh --check-config)" == adhoc ]]
for field in "${fields[@]}"; do export "$field=placeholder"; done
[[ "$(bash scripts/sign-release.sh --check-config)" == notarized ]]
for field in "${fields[@]}"; do
    if (unset "$field"; bash scripts/sign-release.sh --check-config 2>/dev/null); then
        echo "Unexpected signing configuration accepted without $field" >&2
        exit 1
    fi
done
echo "Verified both signing paths and rejection of incomplete configurations."
