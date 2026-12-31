#!/bin/bash
# Needs Xcode, a booted iPhone simulator and the xcodeproj Ruby gem.
set -euo pipefail
device="${1:?Pass the UDID of a booted iPhone simulator}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
xcrun simctl list devices booted | grep -F "($device) (Booted)" >/dev/null
out="$(mktemp -d /private/tmp/CamperReady-ScannerUI.XXXXXX)"
echo "Build and test results in $out"
cp "$root/Scripts/ScannerUITest/Review.swift" "$out/"
cd "$out"
ruby "$root/Scripts/ScannerUITest/project.rb"
destination="platform=iOS Simulator,id=$device"
xcodebuild -project "$root/CamperReady.xcodeproj" -scheme CamperReady -configuration Debug \
  -derivedDataPath "$out/App" -destination "$destination" build
xcrun simctl install "$device" "$out/App/Build/Products/Debug-iphonesimulator/CamperReady.app"
xcodebuild -project Review.xcodeproj -scheme Review -destination "$destination" \
  -derivedDataPath "$out/Tests" -parallel-testing-enabled NO test
