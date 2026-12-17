#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
sdk="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
platform="$sdk/platforms/android-36/android.jar"
mkdir -p build/helper
javac --release 17 -encoding UTF-8 -cp "$platform" -d build/helper Helper/AppList.java
"$sdk/build-tools/36.0.0/d8" --lib "$platform" --min-api 33 --output build/AppList.jar build/helper/AppList.class
