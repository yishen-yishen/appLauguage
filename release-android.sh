#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
sdk="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
tools="$sdk/build-tools/36.0.0"
keyDir="${APP_LANGUAGE_KEY_DIR:-$HOME/.android/app-language-release}"
out="app/build/outputs/apk/release"
if [[ ! -r "$keyDir/release.p12" || ! -r "$keyDir/store.pass" ]]; then
    echo "Set APP_LANGUAGE_KEY_DIR to a directory containing release.p12 and store.pass." >&2
    exit 1
fi
./gradlew :app:assembleRelease "$@"
"$tools/apksigner" sign --ks "$keyDir/release.p12" --ks-key-alias applanguage \
    --ks-pass "file:$keyDir/store.pass" --out "$out/app-release.apk" "$out/app-release-unsigned.apk"
"$tools/apksigner" verify --verbose --print-certs "$out/app-release.apk"
"$tools/zipalign" -c 4 "$out/app-release.apk"
