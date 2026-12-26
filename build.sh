#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
APP_BUNDLE="$BUILD_DIR/TemizMac.app"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
INSTALL_DIR="${INSTALL_DIR:-$HOME/Applications}"

rm -rf "$BUILD_DIR"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"
mkdir -p "$ICONSET_DIR"

echo "1/4 Uygulama ikonu üretiliyor..."
swift - "$ICONSET_DIR" << 'EOF'
import AppKit
import Foundation

let iconsetPath = CommandLine.arguments[1]

func renderIcon(size: Int) -> Data? {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let s = CGFloat(size)
    let pad = s * 0.08
    let rect = NSRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2)
    let radius = rect.width * 0.225

    // Background squircle gradient
    let bgPath = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    let gradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.05, green: 0.12, blue: 0.26, alpha: 1.0),
        NSColor(calibratedRed: 0.04, green: 0.38, blue: 0.68, alpha: 1.0),
        NSColor(calibratedRed: 0.10, green: 0.72, blue: 0.86, alpha: 1.0)
    ])!
    gradient.draw(in: bgPath, angle: 55)

    // Subtle inner border
    NSColor.white.withAlphaComponent(0.22).setStroke()
    bgPath.lineWidth = max(1.0, s * 0.012)
    bgPath.stroke()

    // Draw SF Symbols keyboard & sparkles
    if let kbSymbol = NSImage(systemSymbolName: "keyboard.fill", accessibilityDescription: nil) {
        let cfg = NSImage.SymbolConfiguration(pointSize: s * 0.36, weight: .medium)
            .applying(.init(hierarchicalColor: .white))
        if let configured = kbSymbol.withSymbolConfiguration(cfg) {
            let imgSize = configured.size
            let targetRect = NSRect(
                x: (s - imgSize.width) / 2.0,
                y: (s - imgSize.height) / 2.0 - s * 0.07,
                width: imgSize.width,
                height: imgSize.height
            )
            configured.draw(in: targetRect)
        }
    }

    if let sparkSymbol = NSImage(systemSymbolName: "sparkles", accessibilityDescription: nil) {
        let cfg = NSImage.SymbolConfiguration(pointSize: s * 0.23, weight: .bold)
            .applying(.init(paletteColors: [NSColor(calibratedRed: 0.45, green: 1.0, blue: 0.82, alpha: 1.0)]))
        if let configured = sparkSymbol.withSymbolConfiguration(cfg) {
            let imgSize = configured.size
            let targetRect = NSRect(
                x: (s - imgSize.width) / 2.0 + s * 0.14,
                y: (s - imgSize.height) / 2.0 + s * 0.17,
                width: imgSize.width,
                height: imgSize.height
            )
            configured.draw(in: targetRect)
        }
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, px) in specs {
    if let data = renderIcon(size: px) {
        let url = URL(fileURLWithPath: iconsetPath).appendingPathComponent(name)
        try data.write(to: url)
    }
}
EOF

iconutil -c icns "$ICONSET_DIR" -o "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET_DIR"

echo "2/4 Swift kaynak kodları derleniyor..."
cp "$PROJECT_DIR/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

swiftc -O -swift-version 5 \
    "$PROJECT_DIR/Sources/InputBlocker.swift" \
    "$PROJECT_DIR/Sources/CleaningOverlayView.swift" \
    "$PROJECT_DIR/Sources/MainWindowView.swift" \
    "$PROJECT_DIR/Sources/AppMain.swift" \
    -framework AppKit \
    -framework SwiftUI \
    -framework ApplicationServices \
    -framework Carbon \
    -framework IOKit \
    -o "$APP_BUNDLE/Contents/MacOS/TemizMac"

echo "3/4 Uygulama imzalanıyor..."
codesign --force --deep --sign - "$APP_BUNDLE"

if [[ "${1:-}" != "--no-install" ]]; then
    echo "4/4 $INSTALL_DIR klasörüne kuruluyor..."
    mkdir -p "$INSTALL_DIR"
    rm -rf "$INSTALL_DIR/TemizMac.app"
    cp -R "$APP_BUNDLE" "$INSTALL_DIR/TemizMac.app"

    # Eski derlemeye ait geçersiz (CDHash) Erişilebilirlik kaydını temizle
    /usr/bin/tccutil reset Accessibility com.ayberksekin.TemizMac || true

    echo "Derleme ve kurulum tamamlandı: $INSTALL_DIR/TemizMac.app"
else
    echo "4/4 Derleme tamamlandı: $APP_BUNDLE"
fi
