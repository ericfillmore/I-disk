import AppKit
import Foundation

// 生成 1024x1024 大厂工业风（钛空深灰金属 + 冷银符号）圆角矩形图标
let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))

image.lockFocus()
let rect = NSRect(x: 48, y: 48, width: size - 96, height: size - 96)
let path = NSBezierPath(roundedRect: rect, xRadius: 210, yRadius: 210)

// 沉稳钛空石板灰渐变
let bgGradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.11, green: 0.13, blue: 0.18, alpha: 1.0),
    NSColor(calibratedRed: 0.19, green: 0.23, blue: 0.30, alpha: 1.0)
])!
bgGradient.draw(in: path, angle: -60)

// 底部微弱精密冷蓝环境光晕（极其克制）
NSGraphicsContext.saveGraphicsState()
path.addClip()
let glowRect = NSRect(x: size * 0.15, y: -size * 0.1, width: size * 0.7, height: size * 0.5)
let glowGrad = NSGradient(
    starting: NSColor(calibratedRed: 0.23, green: 0.51, blue: 0.96, alpha: 0.22),
    ending: NSColor.clear
)!
glowGrad.draw(in: glowRect, relativeCenterPosition: NSPoint(x: 0, y: 0))
NSGraphicsContext.restoreGraphicsState()

// 细腻金属内高光描边
NSColor.white.withAlphaComponent(0.18).setStroke()
path.lineWidth = 6
path.stroke()

if let symbol = NSImage(systemSymbolName: "externaldrive.fill.badge.checkmark", accessibilityDescription: nil) {
    let config = NSImage.SymbolConfiguration(pointSize: 400, weight: .regular)
    if let configured = symbol.withSymbolConfiguration(config) {
        let tinted = NSImage(size: configured.size)
        tinted.lockFocus()
        let symRect = NSRect(origin: .zero, size: configured.size)
        let symGrad = NSGradient(colors: [
            NSColor(calibratedWhite: 0.98, alpha: 1.0),
            NSColor(calibratedRed: 0.78, green: 0.83, blue: 0.90, alpha: 1.0)
        ])!
        configured.draw(in: symRect)
        NSGraphicsContext.current?.cgContext.setBlendMode(.sourceIn)
        symGrad.draw(in: symRect, angle: -90)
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
