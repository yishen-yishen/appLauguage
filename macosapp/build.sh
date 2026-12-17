#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
sdk="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
app="$PWD/build/应用语言.app"
contents="$app/Contents"
if [[ ! -x "$sdk/platform-tools/adb" ]]; then
    echo 'Android SDK Platform-Tools not found. Set ANDROID_HOME.' >&2
    exit 1
fi
./helper.sh
for arch in arm64 x86_64; do
    triple="$arch-apple-macosx14.0"
    swift build -c release --triple "$triple"
    bin=$(swift build -c release --triple "$triple" --show-bin-path)
    cp "$bin/AppLanguage" "build/AppLanguage-$arch"
done
mkdir -p "$contents"/{MacOS,Helpers,Resources} build/AppIcon.iconset
swift Helper/Icon.swift
iconutil -c icns build/AppIcon.iconset -o "$contents/Resources/AppIcon.icns"
cp Info.plist "$contents/"
cp build/AppList.jar "$contents/Resources/"
cp "$sdk/platform-tools/NOTICE.txt" "$contents/Resources/PlatformTools-NOTICE.txt"
install -m 755 "$sdk/platform-tools/adb" "$contents/Helpers/adb"
lipo -create build/AppLanguage-arm64 build/AppLanguage-x86_64 -output "$contents/MacOS/AppLanguage"
chmod 755 "$contents/MacOS/AppLanguage"
codesign --force --sign - "$contents/Helpers/adb"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" build/AppLanguage-macOS.zip
echo "$app"
