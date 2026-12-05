import AppKit
import Foundation

// 生成 1024x1024 方案 A：胡桃木书房拟物风图标（胡桃木底盘 + 黄铜镶边 + 奶油铝硬盘 + 绿 LED + 玻璃高光）
let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))

image.lockFocus()
let outerRect = NSRect(x: 48, y: 48, width: size - 96, height: size - 96)
let iconPath = NSBezierPath(roundedRect: outerRect, xRadius: 210, yRadius: 210)

// 外框投影
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
shadow.shadowOffset = NSSize(width: 0, height: -14)
shadow.shadowBlurRadius = 26
shadow.set()
NSColor(calibratedRed: 0.25, green: 0.14, blue: 0.08, alpha: 1.0).setFill()
iconPath.fill()
NSGraphicsContext.restoreGraphicsState()

NSGraphicsContext.saveGraphicsState()
iconPath.addClip()

// 1. 温润深胡桃木渐变底盘
let woodGrad = NSGradient(colors: [
    NSColor(calibratedRed: 0.46, green: 0.28, blue: 0.16, alpha: 1.0),
    NSColor(calibratedRed: 0.31, green: 0.18, blue: 0.10, alpha: 1.0),
    NSColor(calibratedRed: 0.21, green: 0.12, blue: 0.06, alpha: 1.0)
])!
woodGrad.draw(in: outerRect, angle: -80)

// 细腻实木纹理线条
NSColor(calibratedRed: 0.12, green: 0.06, blue: 0.03, alpha: 0.22).setStroke()
for y in stride(from: outerRect.minY, to: outerRect.maxY, by: 14) {
    let grain = NSBezierPath()
    grain.move(to: NSPoint(x: outerRect.minX, y: y))
    grain.curve(
        to: NSPoint(x: outerRect.maxX, y: y + 4),
        controlPoint1: NSPoint(x: outerRect.minX + 300, y: y - 5),
        controlPoint2: NSPoint(x: outerRect.minX + 650, y: y + 7)
    )
    grain.lineWidth = 2.0
    grain.stroke()
}

// 2. 暖黄铜内镶边
let brassRect = outerRect.insetBy(dx: 22, dy: 22)
let brassPath = NSBezierPath(roundedRect: brassRect, xRadius: 190, yRadius: 190)
NSColor(calibratedRed: 0.85, green: 0.70, blue: 0.45, alpha: 0.45).setStroke()
brassPath.lineWidth = 5
brassPath.stroke()

// 3. 中央奶油金属质感立体硬盘
let driveThickness = NSRect(x: 212, y: 244, width: 600, height: 110)
let thicknessPath = NSBezierPath(roundedRect: driveThickness, xRadius: 42, yRadius: 42)
NSGradient(colors: [
    NSColor(calibratedRed: 0.62, green: 0.54, blue: 0.44, alpha: 1.0),
    NSColor(calibratedRed: 0.40, green: 0.34, blue: 0.26, alpha: 1.0)
])!.draw(in: thicknessPath, angle: -90)

let driveBody = NSRect(x: 212, y: 274, width: 600, height: 420)
let drivePath = NSBezierPath(roundedRect: driveBody, xRadius: 44, yRadius: 44)
NSGradient(colors: [
    NSColor(calibratedRed: 0.98, green: 0.95, blue: 0.89, alpha: 1.0),
    NSColor(calibratedRed: 0.89, green: 0.83, blue: 0.73, alpha: 1.0),
    NSColor(calibratedRed: 0.78, green: 0.70, blue: 0.58, alpha: 1.0)
])!.draw(in: drivePath, angle: -90)

NSColor(calibratedRed: 0.88, green: 0.75, blue: 0.54, alpha: 0.9).setStroke()
drivePath.lineWidth = 4
drivePath.stroke()

// 四角黄铜小螺丝
for pt in [
    NSPoint(x: 256, y: 650), NSPoint(x: 768, y: 650),
    NSPoint(x: 256, y: 318), NSPoint(x: 768, y: 318)
] {
    let sPath = NSBezierPath(ovalIn: NSRect(x: pt.x - 11, y: pt.y - 11, width: 22, height: 22))
    NSColor(calibratedRed: 0.68, green: 0.52, blue: 0.30, alpha: 1.0).setFill()
    sPath.fill()
}

// 复古森林绿 LED 指示灯
let ledPath = NSBezierPath(roundedRect: NSRect(x: 268, y: 266, width: 66, height: 18), xRadius: 9, yRadius: 9)
NSColor(calibratedRed: 0.25, green: 0.82, blue: 0.40, alpha: 1.0).setFill()
ledPath.fill()

// 中央精密盘片环
let platterPath = NSBezierPath(ovalIn: NSRect(x: 412, y: 384, width: 200, height: 200))
NSGradient(colors: [
    NSColor(calibratedRed: 0.76, green: 0.65, blue: 0.48, alpha: 1.0),
    NSColor(calibratedRed: 0.93, green: 0.87, blue: 0.76, alpha: 1.0),
    NSColor(calibratedRed: 0.64, green: 0.52, blue: 0.36, alpha: 1.0)
])!.draw(in: platterPath, angle: -45)

let hubPath = NSBezierPath(ovalIn: NSRect(x: 482, y: 454, width: 60, height: 60))
NSColor(calibratedRed: 0.36, green: 0.24, blue: 0.14, alpha: 1.0).setFill()
hubPath.fill()

// 4. iPhone 4 经典顶部玻璃高光反光层
let glossPath = NSBezierPath()
glossPath.move(to: NSPoint(x: outerRect.minX, y: outerRect.maxY))
glossPath.line(to: NSPoint(x: outerRect.maxX, y: outerRect.maxY))
glossPath.line(to: NSPoint(x: outerRect.maxX, y: outerRect.midY + 60))
glossPath.curve(
    to: NSPoint(x: outerRect.minX, y: outerRect.midY + 60),
    controlPoint1: NSPoint(x: outerRect.midX + 180, y: outerRect.midY - 30),
    controlPoint2: NSPoint(x: outerRect.midX - 180, y: outerRect.midY - 30)
)
glossPath.close()

NSGradient(colors: [
    NSColor.white.withAlphaComponent(0.38),
    NSColor.white.withAlphaComponent(0.06)
])!.draw(in: glossPath, angle: -90)

NSGraphicsContext.restoreGraphicsState()

NSColor(calibratedRed: 0.90, green: 0.76, blue: 0.56, alpha: 0.45).setStroke()
iconPath.lineWidth = 5
iconPath.stroke()

image.unlockFocus()

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
if let tiff = image.tiffRepresentation,
   let rep = NSBitmapImageRep(data: tiff),
   let png = rep.representation(using: .png, properties: [:]) {
    try png.write(to: URL(fileURLWithPath: outPath))
}
