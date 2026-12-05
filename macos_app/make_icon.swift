import AppKit
import Foundation

// 生成 1024x1024 大厂风格圆角矩形渐变 App 图标
let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))

image.lockFocus()
let rect = NSRect(x: 48, y: 48, width: size - 96, height: size - 96)
let path = NSBezierPath(roundedRect: rect, xRadius: 210, yRadius: 210)

let gradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.08, green: 0.45, blue: 0.98, alpha: 1.0),
    NSColor(calibratedRed: 0.04, green: 0.72, blue: 0.95, alpha: 1.0)
])!
gradient.draw(in: path, angle: -45)

// 内部柔和微光边框
NSColor.white.withAlphaComponent(0.25).setStroke()
path.lineWidth = 8
path.stroke()

if let symbol = NSImage(systemSymbolName: "externaldrive.fill.badge.checkmark", accessibilityDescription: nil) {
    let config = NSImage.SymbolConfiguration(pointSize: 420, weight: .medium)
    if let configured = symbol.withSymbolConfiguration(config) {
        let tinted = NSImage(size: configured.size)
        tinted.lockFocus()
        NSColor.white.set()
        let symRect = NSRect(origin: .zero, size: configured.size)
        configured.draw(in: symRect)
        symRect.fill(using: .sourceAtop)
        tinted.unlockFocus()

        let drawRect = NSRect(
            x: (size - configured.size.width) / 2,
            y: (size - configured.size.height) / 2,
            width: configured.size.width,
            height: configured.size.height
        )
        tinted.draw(in: drawRect)
    }
}
image.unlockFocus()

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
if let tiff = image.tiffRepresentation,
   let rep = NSBitmapImageRep(data: tiff),
   let png = rep.representation(using: .png, properties: [:]) {
    try png.write(to: URL(fileURLWithPath: outPath))
}
