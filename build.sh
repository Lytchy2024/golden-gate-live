#!/bin/zsh
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="${1:-$HOME/Applications}"
APP_DIR="$OUT_DIR/Golden Gate Live.app"

mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

if [ -f "$SRC_DIR/assets/AppIcon.icns" ]; then
    cp -p "$SRC_DIR/assets/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
fi

cat << 'PLIST' > "$APP_DIR/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>GoldenGateLive</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>lu.softswirl.goldengate-live</string>
    <key>CFBundleName</key>
    <string>Golden Gate Live</string>
    <key>CFBundleDisplayName</key>
    <string>Golden Gate Live</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.1</string>
    <key>CFBundleVersion</key>
    <string>3</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

if [ -d "/Applications/Xcode.app/Contents/Developer" ]; then
    DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" /usr/bin/swiftc -O -swift-version 5 \
        "$SRC_DIR/main.swift" \
        -framework Cocoa -framework AVFoundation -framework CoreGraphics -framework QuartzCore -framework ServiceManagement \
        -o "$APP_DIR/Contents/MacOS/GoldenGateLive"
else
    xcrun swiftc -O -swift-version 5 \
        "$SRC_DIR/main.swift" \
        -framework Cocoa -framework AVFoundation -framework CoreGraphics -framework QuartzCore -framework ServiceManagement \
        -o "$APP_DIR/Contents/MacOS/GoldenGateLive"
fi

codesign --force --deep --sign - "$APP_DIR"
echo "Built: $APP_DIR"
