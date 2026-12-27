#!/bin/zsh
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-1.1.0}"
WORK_DIR="/tmp/gg-dmg-work"
OUT_DMG="${2:-/tmp/Golden-Gate-Live-v${VERSION}.dmg}"

rm -rf "$WORK_DIR" "$OUT_DMG"
mkdir -p "$WORK_DIR/stage/.background"

# 1. Build Universal Binary App into staging folder
"$SRC_DIR/build.sh" "$WORK_DIR/stage"
APP_BUNDLE="$WORK_DIR/stage/Golden Gate Live.app"

FRAMEWORKS=(-framework Cocoa -framework SwiftUI -framework AVFoundation -framework CoreGraphics -framework QuartzCore -framework ServiceManagement)
if [ -d "/Applications/Xcode.app/Contents/Developer" ]; then
    DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" /usr/bin/swiftc -O -swift-version 5 -target arm64-apple-macos14.0 "$SRC_DIR/main.swift" "${FRAMEWORKS[@]}" -o "$WORK_DIR/bin_arm64"
    DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" /usr/bin/swiftc -O -swift-version 5 -target x86_64-apple-macos14.0 "$SRC_DIR/main.swift" "${FRAMEWORKS[@]}" -o "$WORK_DIR/bin_x86_64"
    lipo -create "$WORK_DIR/bin_arm64" "$WORK_DIR/bin_x86_64" -output "$APP_BUNDLE/Contents/MacOS/GoldenGateLive"
    rm -f "$WORK_DIR/bin_arm64" "$WORK_DIR/bin_x86_64"
    codesign --force --deep --sign - "$APP_BUNDLE"
fi

# 2. Generate 660x420 DMG Drag-to-Applications background image
cat << 'SWIFT' > "$WORK_DIR/gen_bg.swift"
import Cocoa

let W: CGFloat = 660, H: CGFloat = 420
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
)!
NSGraphicsContext.saveGraphicsState()
let gctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = gctx
let cg = gctx.cgContext
let cs = CGColorSpaceCreateDeviceRGB()

let bg = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.05, green: 0.08, blue: 0.17, alpha: 1),
    CGColor(red: 0.10, green: 0.13, blue: 0.25, alpha: 1),
    CGColor(red: 0.17, green: 0.11, blue: 0.22, alpha: 1)
] as CFArray, locations: [0, 0.6, 1])!
cg.drawLinearGradient(bg, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])

// Subtle decorative ocean wave at bottom
let wp = NSBezierPath()
wp.move(to: NSPoint(x: 0, y: 0))
for i in 0...60 {
    let f = CGFloat(i) / 60.0
    wp.line(to: NSPoint(x: W * f, y: 54 + sin(f * .pi * 3.0) * 10))
}
wp.line(to: NSPoint(x: W, y: 0))
wp.close()
NSColor(calibratedRed: 0.12, green: 0.45, blue: 0.75, alpha: 0.18).setFill()
wp.fill()

// Title & instructions
let pStyle = NSMutableParagraphStyle()
pStyle.alignment = .center

NSString(string: "Golden Gate Live").draw(in: NSRect(x: 0, y: H - 72, width: W, height: 34), withAttributes: [
    .font: NSFont.systemFont(ofSize: 25, weight: .bold),
    .foregroundColor: NSColor.white,
    .paragraphStyle: pStyle
])
NSString(string: "Drag Golden Gate Live to Applications · Zum Installieren in Programme ziehen").draw(in: NSRect(x: 0, y: H - 98, width: W, height: 22), withAttributes: [
    .font: NSFont.systemFont(ofSize: 13, weight: .medium),
    .foregroundColor: NSColor(calibratedWhite: 0.78, alpha: 1),
    .paragraphStyle: pStyle
])

// Glowing arrow between (175, 205) and (485, 205)
let arrowY: CGFloat = H - 210
let shaft = NSBezierPath()
shaft.lineWidth = 4.5
shaft.lineCapStyle = .round
shaft.move(to: NSPoint(x: 280, y: arrowY))
shaft.line(to: NSPoint(x: 372, y: arrowY))
NSColor(calibratedRed: 0.96, green: 0.56, blue: 0.28, alpha: 0.92).setStroke()
shaft.stroke()

let head = NSBezierPath()
head.lineWidth = 4.5
head.lineCapStyle = .round
head.lineJoinStyle = .round
head.move(to: NSPoint(x: 356, y: arrowY + 15))
head.line(to: NSPoint(x: 375, y: arrowY))
head.line(to: NSPoint(x: 356, y: arrowY - 15))
head.stroke()

NSGraphicsContext.restoreGraphicsState()
let outURL = URL(fileURLWithPath: CommandLine.arguments[1])
try rep.representation(using: .png, properties: [:])!.write(to: outURL)
SWIFT

DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer /usr/bin/swiftc -O "$WORK_DIR/gen_bg.swift" -framework Cocoa -o "$WORK_DIR/gen_bg"
"$WORK_DIR/gen_bg" "$WORK_DIR/stage/.background/bg.png"

ln -s /Applications "$WORK_DIR/stage/Applications"
if [ -f "$SRC_DIR/assets/AppIcon.icns" ]; then
    cp -p "$SRC_DIR/assets/AppIcon.icns" "$WORK_DIR/stage/.VolumeIcon.icns"
fi

# 3. Create writable DMG, style Finder icon view, and compress to UDZO
RW_DMG="$WORK_DIR/rw.dmg"
hdiutil create -srcfolder "$WORK_DIR/stage" -volname "Golden Gate Live" -fs HFS+ -fsargs "-c c=64,a=16,e=16" -format UDRW -size 24m "$RW_DMG"

ATTACH_OUT=$(hdiutil attach -readwrite -noverify -noautoopen "$RW_DMG")
DEV_NAME=$(echo "$ATTACH_OUT" | egrep '^/dev/' | head -n 1 | awk '{print $1}')
MOUNT_DIR="/Volumes/Golden Gate Live"

if [ -f "$MOUNT_DIR/.VolumeIcon.icns" ] && [ -x "/usr/bin/SetFile" ]; then
    /usr/bin/SetFile -a C "$MOUNT_DIR" || true
fi

osascript << 'APPLESCRIPT' || true
with timeout of 6 seconds
    tell application "Finder"
        tell disk "Golden Gate Live"
            open
            set current view of container window to icon view
            set toolbar visible of container window to false
            set statusbar visible of container window to false
            set the bounds of container window to {220, 180, 880, 600}
            set theViewOptions to the icon view options of container window
            set arrangement of theViewOptions to not arranged
            set icon size of theViewOptions to 108
            set text size of theViewOptions to 13
            set background picture of theViewOptions to file ".background:bg.png"
            set position of item "Golden Gate Live.app" of container window to {175, 210}
            set position of item "Applications" of container window to {485, 210}
            delay 1
            close
        end tell
    end tell
end timeout
APPLESCRIPT

chflags hidden "$MOUNT_DIR/.background" 2>/dev/null || true
[ -f "$MOUNT_DIR/.VolumeIcon.icns" ] && chflags hidden "$MOUNT_DIR/.VolumeIcon.icns" 2>/dev/null || true
sync
sleep 1
hdiutil detach "$DEV_NAME" -quiet || hdiutil detach "$DEV_NAME" -force

hdiutil convert "$RW_DMG" -format UDZO -imagekey zlib-level=9 -o "$OUT_DMG"
rm -rf "$WORK_DIR"
echo "DMG_READY=$OUT_DMG"
