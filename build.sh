#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
swift build -c release
swift makeicon.swift
rm -rf build && mkdir -p build/Quran30.app/Contents/{MacOS,Resources}
C=build/Quran30.app/Contents
cp "$(swift build -c release --show-bin-path)/Quran30" $C/MacOS/
iconutil -c icns AppIcon.iconset -o $C/Resources/AppIcon.icns
cat > $C/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Quran30</string>
<key>CFBundleIdentifier</key><string>local.quran30</string>
<key>CFBundleName</key><string>Quran30</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
</dict></plist>
PLIST
codesign --force --sign - build/Quran30.app
rm -rf /Applications/Quran30.app
ditto build/Quran30.app /Applications/Quran30.app
echo "Installed to /Applications/Quran30.app"
