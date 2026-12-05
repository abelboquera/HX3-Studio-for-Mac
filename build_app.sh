#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="HX3 Studio"
BUNDLE_DIR="$PROJECT_DIR/build/${APP_NAME}.app"
CONTENTS_DIR="$BUNDLE_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "==> Building HX3Studio (release)..."
cd "$PROJECT_DIR"
swift build -c release

BIN_PATH="$PROJECT_DIR/.build/release/HX3Studio"
if [ ! -f "$BIN_PATH" ]; then
    echo "ERROR: Built binary not found at $BIN_PATH"
    exit 1
fi

echo "==> Creating macOS .app bundle at $BUNDLE_DIR..."
rm -rf "$BUNDLE_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/HX3Studio"
chmod +x "$MACOS_DIR/HX3Studio"

cat > "$CONTENTS_DIR/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>HX3Studio</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.boquerainstruments.hx3studio</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>HX3 Studio</string>
    <key>CFBundleDisplayName</key>
    <string>HX3 Studio</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.music</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

echo "==> Generating custom Hammond-style AppIcon.icns..."
ICONSET_DIR="$PROJECT_DIR/build/AppIcon.iconset"
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

swift - "$ICONSET_DIR/icon_512x512@2x.png" << 'SWIFT_EOF'
import AppKit

let outPath = CommandLine.arguments[1]
let size = NSSize(width: 1024, height: 1024)
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: 1024,
    pixelsHigh: 1024,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = ctx
let cg = ctx.cgContext

// Rounded macOS squircle background (dark obsidian walnut gradient)
let bounds = CGRect(x: 64, y: 64, width: 896, height: 896)
let bgPath = NSBezierPath(roundedRect: bounds, xRadius: 200, yRadius: 200)
let grad = NSGradient(
    starting: NSColor(red: 0.16, green: 0.13, blue: 0.10, alpha: 1.0),
    ending: NSColor(red: 0.06, green: 0.05, blue: 0.045, alpha: 1.0)
)!
grad.draw(in: bgPath, angle: -90)

// Brass border ring
NSColor(red: 0.878, green: 0.627, blue: 0.231, alpha: 0.65).setStroke()
bgPath.lineWidth = 14
bgPath.stroke()

// 5 iconic Hammond drawbars (88842 contour)
let heights: [CGFloat] = [500, 440, 480, 290, 220]
let capColors: [NSColor] = [
    NSColor(red: 0.48, green: 0.27, blue: 0.14, alpha: 1), // brown
    NSColor(red: 0.48, green: 0.27, blue: 0.14, alpha: 1), // brown
    NSColor(red: 0.94, green: 0.90, blue: 0.82, alpha: 1), // ivory
    NSColor(red: 0.94, green: 0.90, blue: 0.82, alpha: 1), // ivory
    NSColor(red: 0.878, green: 0.627, blue: 0.231, alpha: 1) // brass accent
]

let startX: CGFloat = 216
let spacing: CGFloat = 148
let topY: CGFloat = 830

for i in 0..<5 {
    let cx = startX + CGFloat(i) * spacing
    // Recessed channel
    let slot = NSBezierPath(roundedRect: CGRect(x: cx - 22, y: 270, width: 44, height: 550), xRadius: 16, yRadius: 16)
    NSColor(white: 0.03, alpha: 0.7).setFill()
    slot.fill()

    // Metallic stem
    let h = heights[i]
    let stemRect = CGRect(x: cx - 18, y: topY - h, width: 36, height: h)
    let stemGrad = NSGradient(
        starting: NSColor(white: 0.42, alpha: 1),
        ending: NSColor(white: 0.72, alpha: 1)
    )!
    stemGrad.draw(in: NSBezierPath(rect: stemRect), angle: 0)

    // Drawbar tip cap
    let capRect = CGRect(x: cx - 44, y: topY - h - 42, width: 88, height: 74)
    let capPath = NSBezierPath(roundedRect: capRect, xRadius: 16, yRadius: 16)
    capColors[i].setFill()
    capPath.fill()
    NSColor(white: 1.0, alpha: 0.25).setStroke()
    capPath.lineWidth = 4
    capPath.stroke()
}

// Bottom "HX3" badge text
let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 112, weight: .heavy),
    .foregroundColor: NSColor(red: 0.945, green: 0.914, blue: 0.855, alpha: 0.95),
    .kern: 12
]
let title = NSAttributedString(string: "HX3", attributes: attrs)
let tSize = title.size()
title.draw(at: NSPoint(x: (1024 - tSize.width) / 2, y: 122))

NSGraphicsContext.restoreGraphicsState()
let png = rep.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: outPath))
SWIFT_EOF

# Build multi-resolution iconset with sips
sips -z 16 16     "$ICONSET_DIR/icon_512x512@2x.png" --out "$ICONSET_DIR/icon_16x16.png" >/dev/null
sips -z 32 32     "$ICONSET_DIR/icon_512x512@2x.png" --out "$ICONSET_DIR/icon_16x16@2x.png" >/dev/null
sips -z 32 32     "$ICONSET_DIR/icon_512x512@2x.png" --out "$ICONSET_DIR/icon_32x32.png" >/dev/null
sips -z 64 64     "$ICONSET_DIR/icon_512x512@2x.png" --out "$ICONSET_DIR/icon_32x32@2x.png" >/dev/null
sips -z 128 128   "$ICONSET_DIR/icon_512x512@2x.png" --out "$ICONSET_DIR/icon_128x128.png" >/dev/null
sips -z 256 256   "$ICONSET_DIR/icon_512x512@2x.png" --out "$ICONSET_DIR/icon_128x128@2x.png" >/dev/null
sips -z 256 256   "$ICONSET_DIR/icon_512x512@2x.png" --out "$ICONSET_DIR/icon_256x256.png" >/dev/null
sips -z 512 512   "$ICONSET_DIR/icon_512x512@2x.png" --out "$ICONSET_DIR/icon_256x256@2x.png" >/dev/null
sips -z 512 512   "$ICONSET_DIR/icon_512x512@2x.png" --out "$ICONSET_DIR/icon_512x512.png" >/dev/null
iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
rm -rf "$ICONSET_DIR"

echo "==> Ad-hoc signing bundle..."
codesign --force --deep --sign - "$BUNDLE_DIR"

echo "==> SUCCESS: $BUNDLE_DIR"
