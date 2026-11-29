#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
build="$(mktemp -d)"
trap 'rm -rf "$build"' EXIT

xcodebuild -project P4CAN.xcodeproj -scheme P4CAN \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$build" CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO ARCHS=arm64 ONLY_ACTIVE_ARCH=NO build

app="$build/Build/Products/Release-iphoneos/P4CAN.app"
test -f "$app/P4CAN"
test -f "$app/Info.plist"
test ! -d "$app/_CodeSignature"
xcrun lipo -archs "$app/P4CAN" | grep -qw arm64

mkdir "$build/Payload"
ditto "$app" "$build/Payload/P4CAN.app"
mkdir -p dist
ditto -c -k --keepParent "$build/Payload" "$build/P4CAN-unsigned.ipa"
unzip -t "$build/P4CAN-unsigned.ipa"
mv -f "$build/P4CAN-unsigned.ipa" dist/P4CAN-unsigned.ipa
