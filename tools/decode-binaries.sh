#!/bin/sh
# Decode the base64-packed binary assets (Android launcher icons + Gradle
# wrapper jar) that are stored as text so the repo stays pushable via the
# UTF-8-only push tool. Run from the repo root: sh tools/decode-binaries.sh
set -e
cd "$(dirname "$0")/.."
for b in android/app/src/main/res/mipmap-*/ic_launcher.png.b64; do
  base64 -d "$b" > "${b%.b64}"
done
base64 -d android/gradle/wrapper/gradle-wrapper.jar.b64 > android/gradle/wrapper/gradle-wrapper.jar
echo "decoded binaries"
