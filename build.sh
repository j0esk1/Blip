#!/bin/bash
# Builds Blip.app into ./build
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Blip.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -O -swift-version 5 -target arm64-apple-macos14.0 \
  Sources/*.swift -o "$APP/Contents/MacOS/Blip"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Blip</string>
  <key>CFBundleDisplayName</key><string>Blip</string>
  <key>CFBundleIdentifier</key><string>local.blip.desktoppet</string>
  <key>CFBundleExecutable</key><string>Blip</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSMicrophoneUsageDescription</key><string>Blip listens for loud sounds so it can cover its ears, and dances harder to loud music. Sound is never recorded or saved.</string>
  <key>NSDesktopFolderUsageDescription</key><string>Blip watches for new screenshots so it can strike a pose.</string>
  <key>NSLocalNetworkUsageDescription</key><string>Blip looks for friends' Blips on your Wi-Fi so they can visit each other.</string>
  <key>NSBonjourServices</key><array><string>_blipvisit._tcp</string></array>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP" >/dev/null 2>&1
echo "Built $APP"
