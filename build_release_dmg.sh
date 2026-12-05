#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="HX3 Studio"
VERSION="1.0.0"
APP_ID="${APPLE_SIGN_IDENTITY:-Developer ID Application}"
NOTARY_PROFILE="${HX3_NOTARY_PROFILE:-notary}"

BUILD_DIR="$PROJECT_DIR/build"
BUNDLE_DIR="$BUILD_DIR/${APP_NAME}.app"
CONTENTS_DIR="$BUNDLE_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
DMG_OUT="$BUILD_DIR/HX3_Studio_v${VERSION}.dmg"

cd "$PROJECT_DIR"

echo "==> [1/6] Building Universal 2 (arm64 + x86_64) release binary..."
swift build -c release --arch arm64 --arch x86_64
BIN_DIR="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"
UNI_BIN="$BIN_DIR/HX3Studio"
if [[ ! -f "$UNI_BIN" ]]; then
    echo "ERROR: Missing Universal binary at $UNI_BIN"
    exit 1
fi

echo "==> [2/6] Assembling clean Universal 2 bundle at $BUNDLE_DIR..."
rm -rf "$BUNDLE_DIR" "$DMG_OUT"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$UNI_BIN" "$MACOS_DIR/HX3Studio"
chmod +x "$MACOS_DIR/HX3Studio"
ARCHS_OUT="$(lipo -archs "$MACOS_DIR/HX3Studio")"
echo "    Architectures: $ARCHS_OUT"
if [[ "$ARCHS_OUT" != *arm64* || "$ARCHS_OUT" != *x86_64* ]]; then
    echo "ERROR: Expected Universal 2 (arm64 + x86_64), got: $ARCHS_OUT"
    exit 1
fi

cat > "$CONTENTS_DIR/Info.plist" << EOF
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
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.music</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 Boquera Instruments. All rights reserved.</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

echo "==> [3/6] Generating AppIcon.icns..."
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

swift - "$ICONSET_DIR/icon_512x512@2x.png" << 'SWIFT_EOF'
import AppKit

let outPath = CommandLine.arguments[1]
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

let bounds = CGRect(x: 64, y: 64, width: 896, height: 896)
let bgPath = NSBezierPath(roundedRect: bounds, xRadius: 200, yRadius: 200)
let grad = NSGradient(
    starting: NSColor(red: 0.16, green: 0.13, blue: 0.10, alpha: 1.0),
    ending: NSColor(red: 0.06, green: 0.05, blue: 0.045, alpha: 1.0)
)!
grad.draw(in: bgPath, angle: -90)

NSColor(red: 0.878, green: 0.627, blue: 0.231, alpha: 0.65).setStroke()
bgPath.lineWidth = 14
bgPath.stroke()

let heights: [CGFloat] = [500, 440, 480, 290, 220]
let capColors: [NSColor] = [
    NSColor(red: 0.48, green: 0.27, blue: 0.14, alpha: 1),
    NSColor(red: 0.48, green: 0.27, blue: 0.14, alpha: 1),
    NSColor(red: 0.94, green: 0.90, blue: 0.82, alpha: 1),
    NSColor(red: 0.94, green: 0.90, blue: 0.82, alpha: 1),
    NSColor(red: 0.878, green: 0.627, blue: 0.231, alpha: 1)
]

let startX: CGFloat = 216
let spacing: CGFloat = 148
let topY: CGFloat = 830

for i in 0..<5 {
    let cx = startX + CGFloat(i) * spacing
    let slot = NSBezierPath(roundedRect: CGRect(x: cx - 22, y: 270, width: 44, height: 550), xRadius: 16, yRadius: 16)
    NSColor(white: 0.03, alpha: 0.7).setFill()
    slot.fill()

    let h = heights[i]
    let stemRect = CGRect(x: cx - 18, y: topY - h, width: 36, height: h)
    let stemGrad = NSGradient(starting: NSColor(white: 0.42, alpha: 1), ending: NSColor(white: 0.72, alpha: 1))!
    stemGrad.draw(in: NSBezierPath(rect: stemRect), angle: 0)

    let capRect = CGRect(x: cx - 44, y: topY - h - 42, width: 88, height: 74)
    let capPath = NSBezierPath(roundedRect: capRect, xRadius: 16, yRadius: 16)
    capColors[i].setFill()
    capPath.fill()
    NSColor(white: 1.0, alpha: 0.25).setStroke()
    capPath.lineWidth = 4
    capPath.stroke()
}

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
xattr -cr "$BUNDLE_DIR"

echo "==> [4/6] Signing HX3 Studio.app with Developer ID + Hardened Runtime..."
codesign --force --deep --timestamp --options runtime --sign "$APP_ID" "$BUNDLE_DIR"
codesign --verify --strict --deep --verbose=1 "$BUNDLE_DIR"

echo "==> [5/6] Creating drag-to-Applications DMG ($DMG_OUT)..."
STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT
ditto --norsrc --noextattr "$BUNDLE_DIR" "$STAGE_DIR/${APP_NAME}.app"
ln -s /Applications "$STAGE_DIR/Applications"

hdiutil create -volname "${APP_NAME} ${VERSION}" \
    -srcfolder "$STAGE_DIR" \
    -ov -format UDZO \
    "$DMG_OUT"

codesign --force --timestamp --sign "$APP_ID" "$DMG_OUT"
codesign --verify --verbose=1 "$DMG_OUT"

echo "==> [6/6] Notarizing DMG with Apple (keychain profile: $NOTARY_PROFILE)..."
xcrun notarytool submit "$DMG_OUT" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$DMG_OUT"
xcrun stapler validate "$DMG_OUT"
spctl --assess --type open --context context:primary-signature -vv "$DMG_OUT"

# Also update /Applications/HX3 Studio.app with the freshly signed Universal 2 copy
pkill -x HX3Studio || true
rm -rf "/Applications/${APP_NAME}.app"
ditto "$BUNDLE_DIR" "/Applications/${APP_NAME}.app"
# Staple app via quick zip or copy already-notarized app from mounted DMG (DMG notarization covers its inner app!)
xcrun stapler staple "/Applications/${APP_NAME}.app" || true
spctl --assess --type exec -vv "/Applications/${APP_NAME}.app"

echo "==> DONE! Notarized Universal 2 DMG ready at:"
ls -lh "$DMG_OUT"
