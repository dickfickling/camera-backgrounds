#!/bin/sh
set -e
cd "$(dirname "$0")"
app="build/Camera Backgrounds.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp Info.plist "$app/Contents/Info.plist"
swiftc -O -swift-version 5 -parse-as-library -target arm64-apple-macosx15.0 \
  -o "$app/Contents/MacOS/CameraBackgrounds" App.swift Backgrounds.swift
codesign --force --options runtime --sign "${SIGN_IDENTITY:-Apple Development}" "$app"
echo "$app"
