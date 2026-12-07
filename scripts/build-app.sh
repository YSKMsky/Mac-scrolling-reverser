#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

app="dist/Wheel Direction.app"
executable="$app/Contents/MacOS/WheelDirection"
archive="dist/Wheel-Direction.zip"

arm_target=arm64-apple-macosx13.0
intel_target=x86_64-apple-macosx13.0
swift build -c release --triple "$arm_target"
swift build -c release --triple "$intel_target"
arm_build=$(swift build -c release --triple "$arm_target" --show-bin-path)
intel_build=$(swift build -c release --triple "$intel_target" --show-bin-path)

mkdir -p "$app/Contents/MacOS"
cp Resources/Info.plist "$app/Contents/Info.plist"
lipo -create "$arm_build/WheelDirection" "$intel_build/WheelDirection" -output "$executable"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
rm -f "$archive"
ditto -c -k --norsrc --keepParent "$app" "$archive"
printf 'Created %s\n' "$archive"
