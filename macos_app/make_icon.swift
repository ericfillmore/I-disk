import AppKit
import Foundation

// 生成 1024x1024 iPhone 4 / iOS 6 经典拟物风图标（拉丝金属 + 立体硬盘 + LED 指示灯 + 顶部玻璃高光弧）
let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))

image.lockFocus()
let outerRect = NSRect(x: 48, y: 48, width: size - 96, height: size - 96)
let iconPath = NSBezierPath(roundedRect: outerRect, xRadius: 210, yRadius: 210)

// 1. 外框阴影与经典深钢蓝/金属底色
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
shadow.shadowOffset = NSSize(width: 0, height: -14)
shadow.shadowBlurRadius = 26
shadow.set()
NSColor(calibratedRed: 0.16, green: 0.21, blue: 0.29, alpha: 1.0).setFill()
iconPath.fill()
NSGraphicsContext.restoreGraphicsState()

NSGraphicsContext.saveGraphicsState()
iconPath.addClip()

// 经典 iOS 6 深钢蓝-石板灰金属底渐变
let bgGrad = NSGradient(colors: [
    NSColor(calibratedRed: 0.28, green: 0.36, blue: 0.48, alpha: 1.0),
    NSColor(calibratedRed: 0.16, green: 0.22, blue: 0.31, alpha: 1.0),
    NSColor(calibratedRed: 0.10, green: 0.14, blue: 0.20, alpha: 1.0)
])!
bgGrad.draw(in: outerRect, angle: -90)

// 2. 细腻水平拉丝金属纹理
NSColor.white.withAlphaComponent(0.035).setStroke()
for y in stride(from: outerRect.minY, to: outerRect.maxY, by: 6) {
    let line = NSBezierPath()
    line.move(to: NSPoint(x: outerRect.minX, y: y))
    line.line(to: NSPoint(x: outerRect.maxX, y: y))
    line.lineWidth = 1.5
    line.stroke()
}

// 3. 中央立体拟物金属硬盘盒
let driveBody = NSRect(x: 212, y: 270, width: 600, height: 420)
let drivePath = NSBezierPath(roundedRect: driveBody, xRadius: 44, yRadius: 44)

// 硬盘下方的厚度底座（拟物 3D 厚度）
let driveThickness = NSRect(x: 212, y: 244, width: 600, height: 100)
let thicknessPath = NSBezierPath(roundedRect: driveThickness, xRadius: 40, yRadius: 40)
let sideGrad = NSGradient(colors: [
    NSColor(calibratedWhite: 0.36, alpha: 1.0),
    NSColor(calibratedWhite: 0.20, alpha: 1.0)
])!
sideGrad.draw(in: thicknessPath, angle: -90)

// 硬盘正面拉丝铝盖板
let plateGrad = NSGradient(colors: [
    NSColor(calibratedWhite: 0.94, alpha: 1.0),
    NSColor(calibratedWhite: 0.80, alpha: 1.0),
    NSColor(calibratedWhite: 0.68, alpha: 1.0)
])!
plateGrad.draw(in: drivePath, angle: -90)

NSColor.white.withAlphaComponent(0.75).setStroke()
drivePath.lineWidth = 4
drivePath.stroke()

// 四个角的小螺丝孔
let screwPositions = [
    NSPoint(x: 256, y: 646), NSPoint(x: 768, y: 646),
    NSPoint(x: 256, y: 314), NSPoint(x: 768, y: 314)
]
for pt in screwPositions {
    let sRect = NSRect(x: pt.x - 12, y: pt.y - 12, width: 24, height: 24)
    let sPath = NSBezierPath(ovalIn: sRect)
    NSColor(calibratedWhite: 0.45, alpha: 1.0).setFill()
    sPath.fill()
    NSColor.white.withAlphaComponent(0.6).setStroke()
    sPath.lineWidth = 2
    sPath.stroke()
}

// 硬盘面板上的绿色发光 LED 状态灯
let ledRect = NSRect(x: 266, y: 266, width: 64, height: 18)
let ledPath = NSBezierPath(roundedRect: ledRect, xRadius: 9, yRadius: 9)
NSColor(calibratedRed: 0.25, green: 0.92, blue: 0.45, alpha: 1.0).setFill()
ledPath.fill()

// 中央精密盘片圆环凹槽
let platterRect = NSRect(x: 412, y: 380, width: 200, height: 200)
let platterPath = NSBezierPath(ovalIn: platterRect)
let platterGrad = NSGradient(colors: [
    NSColor(calibratedWhite: 0.52, alpha: 1.0),
    NSColor(calibratedWhite: 0.78, alpha: 1.0),
    NSColor(calibratedWhite: 0.42, alpha: 1.0)
])!
platterGrad.draw(in: platterPath, angle: -45)

let centerHub = NSRect(x: 482, y: 450, width: 60, height: 60)
let hubPath = NSBezierPath(ovalIn: centerHub)
NSColor(calibratedWhite: 0.26, alpha: 1.0).setFill()
hubPath.fill()

// 4. iPhone 4 / iOS 6 灵魂元素：顶部弧形玻璃高光反光层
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

let glossGrad = NSGradient(colors: [
    NSColor.white.withAlphaComponent(0.46),
    NSColor.white.withAlphaComponent(0.10)
])!
glossGrad.draw(in: glossPath, angle: -90)

NSGraphicsContext.restoreGraphicsState()

// 外框柔和金属高光描边
NSColor.white.withAlphaComponent(0.32).setStroke()
iconPath.lineWidth = 5
iconPath.stroke()

image.unlockFocus()

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
if let tiff = image.tiffRepresentation,
   let rep = NSBitmapImageRep(data: tiff),
   let png = rep.representation(using: .png, properties: [:]) {
    try png.write(to: URL(fileURLWithPath: outPath))
}
