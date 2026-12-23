import AppKit
import Foundation
import SwiftUI

// MARK: - 方案 A：胡桃木书房 & 羊皮纸质感组件

struct PaperTextureBackground: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.paperBase))
            var x: CGFloat = 0
            while x < size.width {
                ctx.fill(
                    Path(CGRect(x: x, y: 0, width: 1.5, height: size.height)),
                    with: .color(Theme.paperLine.opacity(0.65))
                )
                x += 6
            }
        }
    }
}

struct EtchedDivider: View {
    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color(red: 0.45, green: 0.35, blue: 0.24).opacity(0.16)).frame(height: 1)
            Rectangle().fill(Color.white.opacity(0.85)).frame(height: 1)
        }
    }
}

// 实木置物架隔板（带台面透视高光 + 木板厚度 + 下方阴影）
struct WalnutShelfLedge: View {
    var body: some View {
        VStack(spacing: 0) {
            // 台面斜坡光泽
            LinearGradient(
                colors: [Color(red: 0.64, green: 0.44, blue: 0.27), Theme.shelfTop],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 10)
            .overlay(alignment: .top) {
                Rectangle().fill(Color.white.opacity(0.25)).frame(height: 1)
            }

            // 木板前缘厚度
            LinearGradient(
                colors: [Theme.shelfEdge, Color(red: 0.24, green: 0.14, blue: 0.07)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 12)
            .overlay(alignment: .top) {
                Rectangle().fill(Color(red: 0.88, green: 0.72, blue: 0.52).opacity(0.28)).frame(height: 1)
            }

            // 木板下方环境阴影
            LinearGradient(
                colors: [Color.black.opacity(0.24), Color.clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 10)
        }
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}

// MARK: - 拟物立体按钮样式

struct WoodNavButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Color(red: 0.99, green: 0.95, blue: 0.88))
            .shadow(color: .black.opacity(0.65), radius: 0, y: -1)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: configuration.isPressed
                                    ? [Color(red: 0.20, green: 0.11, blue: 0.06), Color(red: 0.30, green: 0.18, blue: 0.10)]
                                    : [Color(red: 0.36, green: 0.22, blue: 0.12), Color(red: 0.22, green: 0.13, blue: 0.07)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    VStack(spacing: 0) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.white.opacity(configuration.isPressed ? 0.04 : 0.14))
                            .frame(height: 12)
                            .padding(.horizontal, 1)
                            .padding(.top, 1)
                        Spacer()
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.45), lineWidth: 1)
            )
            .shadow(color: Color(red: 0.88, green: 0.72, blue: 0.52).opacity(0.25), radius: 0, y: 1)
    }
}

struct CaramelGlossButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 0, y: -1)
            .padding(.horizontal, 16)
            .padding(.vertical, 8.5)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: configuration.isPressed
                                    ? [Color(red: 0.62, green: 0.30, blue: 0.09), Color(red: 0.78, green: 0.42, blue: 0.16)]
                                    : [Color(red: 0.90, green: 0.55, blue: 0.25), Color(red: 0.70, green: 0.34, blue: 0.10)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    VStack(spacing: 0) {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.45), Color.white.opacity(0.06)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: 15)
                            .padding(.horizontal, 1)
                            .padding(.top, 1)
                        Spacer()
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(Color(red: 0.48, green: 0.22, blue: 0.06), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.20), radius: 2, y: 1.5)
    }
}

struct CreamBevelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(Theme.textPrimary)
            .shadow(color: .white.opacity(0.85), radius: 0, y: 1)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: configuration.isPressed
                                ? [Color(red: 0.87, green: 0.81, blue: 0.72), Color(red: 0.94, green: 0.89, blue: 0.82)]
                                : [Color(red: 1.00, green: 0.99, blue: 0.96), Color(red: 0.91, green: 0.85, blue: 0.76)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Theme.cardBorder, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.10), radius: 1.5, y: 1)
    }
}

struct RubyGlossButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .bold))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 0, y: -1)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: configuration.isPressed
                                ? [Color(red: 0.62, green: 0.14, blue: 0.12), Color(red: 0.78, green: 0.22, blue: 0.18)]
                                : [Color(red: 0.88, green: 0.30, blue: 0.25), Color(red: 0.68, green: 0.15, blue: 0.13)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color(red: 0.45, green: 0.08, blue: 0.07), lineWidth: 1))
            .shadow(color: .black.opacity(0.16), radius: 1.5, y: 1)
    }
}

struct WarmBadge: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
                .shadow(color: color.opacity(0.55), radius: 2)
            Text(text)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(
            Capsule().fill(Color(red: 0.99, green: 0.97, blue: 0.94))
        )
        .overlay(Capsule().strokeBorder(color.opacity(0.35), lineWidth: 1))
    }
}

struct CaramelProgressBar: View {
    let ratio: Double
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.84, green: 0.78, blue: 0.69), Color(red: 0.93, green: 0.89, blue: 0.82)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color(red: 0.56, green: 0.47, blue: 0.36).opacity(0.35), lineWidth: 1)
                    )

                let fillWidth = max(geo.size.width * ratio, 8)
                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.82), tint],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Color.white.opacity(0.38))
                        .frame(height: 4.5)
                        .padding(.horizontal, 1.5)
                        .padding(.top, 1)
                }
                .frame(width: fillWidth)
                .padding(1.5)
            }
        }
        .frame(height: 13)
    }
}

// MARK: - 拟物硬件物件图标（摆放在置物台上的主角）

struct DriveObjectGraphic: View {
    let part: PartitionItem
    let size: CGFloat

    private var ledColor: Color {
        if !part.isMounted { return Color.gray.opacity(0.55) }
        if !part.isExternal { return Theme.statusReady }
        return part.isWritable ? Color(red: 0.24, green: 0.82, blue: 0.40) : Color(red: 0.95, green: 0.62, blue: 0.14)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // 3D 立体底座厚度
            RoundedRectangle(cornerRadius: size * 0.16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: part.isExternal
                            ? [Color(red: 0.52, green: 0.38, blue: 0.25), Color(red: 0.33, green: 0.22, blue: 0.13)]
                            : [Color(white: 0.52), Color(white: 0.34)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size, height: size * 0.86)
                .offset(y: 4)

            // 正面金属/奶油烤漆外壳
            RoundedRectangle(cornerRadius: size * 0.16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: part.isExternal
                            ? [Color(red: 0.99, green: 0.96, blue: 0.90), Color(red: 0.88, green: 0.81, blue: 0.70)]
                            : [Color(white: 0.94), Color(white: 0.78)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.16, style: .continuous)
                        .strokeBorder(
                            part.isExternal
                                ? Color(red: 0.76, green: 0.64, blue: 0.48)
                                : Color(white: 0.58),
                            lineWidth: 1.5
                        )
                )
                .frame(width: size, height: size * 0.86)

            // 中心符号与 LED 指示灯
            VStack(spacing: size * 0.08) {
                Image(systemName: part.isExternal ? "externaldrive.fill" : "internaldrive.fill")
                    .font(.system(size: size * 0.36, weight: .medium))
                    .foregroundStyle(
                        part.isExternal
                            ? Color(red: 0.46, green: 0.28, blue: 0.15)
                            : Color(white: 0.32)
                    )
                    .shadow(color: .white.opacity(0.8), radius: 0, y: 1)

                // LED 发光指示条
                Capsule()
                    .fill(ledColor)
                    .frame(width: size * 0.30, height: max(4, size * 0.06))
                    .shadow(color: ledColor.opacity(0.75), radius: 4)
            }
            .frame(height: size * 0.86)

            // 顶部玻璃微高光
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: size * 0.14, style: .continuous)
                    .fill(Color.white.opacity(0.32))
                    .frame(width: size - 4, height: size * 0.28)
                    .padding(.top, 2)
                Spacer()
            }
            .frame(height: size * 0.86)
        }
        .frame(width: size, height: size * 0.92)
    }
}

// MARK: - 界面一：胡桃木置物台上的单个物件

final class HoverState: ObservableObject {
    @Published var isHovered = false
}

struct ShelfItemView: View {
    let part: PartitionItem
    let isHiddenForHero: Bool
    let onPositionUpdate: (CGPoint, CGPoint) -> Void
    let onSelect: () -> Void

    @ObservedObject private var hover = HoverState()

    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 8) {
                // 拟物硬件图标（记录舞台坐标）
                DriveObjectGraphic(part: part, size: 96)
                    .scaleEffect(78.0 / 96.0)
                    .frame(width: 78, height: 72)
                    .background(
                        GeometryReader { geo in
                            let f = geo.frame(in: .named("stage"))
                            let c = CGPoint(x: f.midX, y: f.midY)
                            Color.clear
                                .onAppear { onPositionUpdate(c, CGPoint(x: c.x, y: c.y + 58)) }
                                .onChange(of: f) { newF in
                                    let nc = CGPoint(x: newF.midX, y: newF.midY)
                                    onPositionUpdate(nc, CGPoint(x: nc.x, y: nc.y + 58))
                                }
                        }
                    )
                    .opacity(isHiddenForHero ? 0 : 1)
                    .shadow(color: .black.opacity(hover.isHovered ? 0.34 : 0.22), radius: hover.isHovered ? 8 : 4, y: hover.isHovered ? 6 : 3)
                    .offset(y: hover.isHovered ? -5 : 0)

                // 黄铜/奶油小铭牌
                VStack(spacing: 2) {
                    Text(part.volumeName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: true, vertical: false)
                        .opacity(isHiddenForHero ? 0 : 1)
                        .lineLimit(1)

                    Text("\(part.fsDisplay) · \(part.sizeHuman)")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .frame(width: 142)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.98, blue: 0.94), Color(red: 0.94, green: 0.89, blue: 0.80)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(hover.isHovered ? Theme.brandAccent.opacity(0.7) : Theme.cardBorder, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
            }
            .padding(.horizontal, 6)
            .padding(.top, 8)
            .padding(.bottom, 6)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.spring(response: 0.25, dampingFraction: 0.72)) {
                hover.isHovered = hovering
            }
        }
    }
}

struct ShelfSectionView: View {
    let title: String
    let subtitle: String
    let parts: [PartitionItem]
    let hiddenID: String?
    let emptyHint: String
    let onPositionUpdate: (String, CGPoint, CGPoint) -> Void
    let onSelect: (PartitionItem) -> Void

    private let columns = [GridItem(.adaptive(minimum: 150, maximum: 175), spacing: 14)]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // 架子小木牌标题
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .shadow(color: .white.opacity(0.85), radius: 0, y: 1)
                Text("\(parts.count)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.brandAccent)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 1.5)
                    .background(Color.white.opacity(0.8), in: Capsule())
                    .overlay(Capsule().strokeBorder(Theme.cardBorder, lineWidth: 1))
                Spacer()
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .shadow(color: .white.opacity(0.85), radius: 0, y: 1)
            }
            .padding(.horizontal, 4)

            // 置物台区域 + 实木架隔板
            VStack(spacing: 0) {
                if parts.isEmpty {
                    HStack(spacing: 12) {
                        Image(systemName: "externaldrive.badge.plus")
                            .font(.system(size: 22))
                            .foregroundStyle(Theme.textSecondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(emptyHint)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("插入后自动摆上置物台，点击即可展开操作")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 26)
                } else {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(parts) { part in
                            ShelfItemView(
                                part: part,
                                isHiddenForHero: hiddenID == part.identifier,
                                onPositionUpdate: { iconPt, titlePt in
                                    onPositionUpdate(part.identifier, iconPt, titlePt)
                                },
                                onSelect: { onSelect(part) }
                            )
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 6)
                }

                // 实木置物板横梁
                WalnutShelfLedge()
            }
        }
    }
}

// MARK: - 界面二：点击展开后的详情操作台

struct DriveDetailView: View {
    let part: PartitionItem
    let drivers: DriverReport
    let isBusy: Bool
    let isExpanded: Bool
    let onTargetIcon: (CGPoint) -> Void
    let onTargetTitle: (CGPoint) -> Void
    let onOpen: () -> Void
    let onEject: () -> Void
    let onRename: () -> Void
    let onFormat: () -> Void
    let onCopyPath: () -> Void

    private var statusBadge: (String, Color) {
        if part.isMounted {
            if !part.isExternal {
                return ("系统内置盘", Theme.textSecondary)
            }
            return part.isWritable ? ("可读写", Theme.statusReady) : ("仅只读", Theme.statusReadOnly)
        }
        return ("未挂载", Theme.textSecondary)
    }

    private var primaryTitle: String {
        if part.isMounted && (part.isWritable || !part.isExternal) {
            return "在 Finder 中打开"
        }
        if part.fsCategory == .ntfs && !drivers.canWriteNTFS {
            return "安装驱动以写入"
        }
        if part.fsCategory == .linuxExt && !drivers.canReadExt {
            return "安装驱动"
        }
        return "以读写模式打开"
    }

    private var barTint: Color {
        guard let ratio = part.usedRatio else { return Theme.brandAccent }
        if ratio > 0.9 { return Color(red: 0.78, green: 0.20, blue: 0.16) }
        if ratio > 0.78 { return Theme.statusReadOnly }
        return Theme.brandAccent
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // 主详情卡片（羊皮纸/手账卡片）
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 20) {
                        // 透明占位符（仅测量图标目标位置，不与标题互相覆盖）
                        Color.clear
                            .frame(width: 96, height: 88)
                            .background(
                                GeometryReader { geo in
                                    let f = geo.frame(in: .named("stage"))
                                    Color.clear
                                        .onAppear {
                                            let dy: CGFloat = isExpanded ? 0 : 14
                                            onTargetIcon(CGPoint(x: f.midX, y: f.midY - dy))
                                        }
                                        .onChange(of: f) { newF in
                                            let dy: CGFloat = isExpanded ? 0 : 14
                                            onTargetIcon(CGPoint(x: newF.midX, y: newF.midY - dy))
                                        }
                                }
                            )

                        VStack(alignment: .leading, spacing: 7) {
                            HStack(spacing: 12) {
                                Text(part.volumeName)
                                    .font(.system(size: 19, weight: .bold))
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                                    .opacity(0)
                                    .background(
                                        GeometryReader { tGeo in
                                            let tf = tGeo.frame(in: .named("stage"))
                                            Color.clear
                                                .onAppear {
                                                    let dy: CGFloat = isExpanded ? 0 : 14
                                                    onTargetTitle(CGPoint(x: tf.midX, y: tf.midY - dy))
                                                }
                                                .onChange(of: tf) { newTF in
                                                    let dy: CGFloat = isExpanded ? 0 : 14
                                                    onTargetTitle(CGPoint(x: newTF.midX, y: newTF.midY - dy))
                                                }
                                        }
                                    )
                                WarmBadge(text: statusBadge.0, color: statusBadge.1)
                                    .opacity(isExpanded ? 1 : 0)
                            }

                            HStack(spacing: 8) {
                                Label(part.fsDisplay, systemImage: "doc.text.fill")
                                Text("·")
                                Label(part.sizeHuman, systemImage: "internaldrive")
                                Text("·")
                                Label(part.protocolName, systemImage: "cable.connector")
                            }
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)

                            Text("设备节点：\(part.deviceNode)")
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundStyle(Theme.textSecondary.opacity(0.85))
                        }
                        Spacer()
                    }

                    EtchedDivider()
                        .transition(.opacity)

                    // 容量进度条
                    if let ratio = part.usedRatio, let space = part.spaceSummary {
                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                Text("存储空间使用情况")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer()
                                Text(String(format: "已用 %.0f%%", ratio * 100))
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(barTint)
                            }
                            CaramelProgressBar(ratio: ratio, tint: barTint)
                            HStack {
                                Text(space)
                                Spacer()
                                if part.isMounted {
                                    Text(part.mountPoint)
                                        .font(.system(size: 11, design: .monospaced))
                                }
                            }
                            .font(.system(size: 11.5))
                            .foregroundStyle(Theme.textSecondary)
                        }
                        .transition(.opacity.combined(with: .offset(y: 8)))
                    } else if part.isMounted {
                        Text("挂载路径：\(part.mountPoint)")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                            .transition(.opacity.combined(with: .offset(y: 8)))
                    }

                    EtchedDivider()
                        .transition(.opacity)

                    // 操作控制台
                    VStack(alignment: .leading, spacing: 10) {
                        Text(part.isExternal ? "可用操作" : "系统内置磁盘（安全保护已锁定高危操作）")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.textSecondary)

                        HStack(spacing: 10) {
                            Button(action: onOpen) {
                                HStack(spacing: 6) {
                                    if isBusy {
                                        ProgressView().controlSize(.small)
                                    } else {
                                        Image(systemName: "folder.fill")
                                    }
                                    Text(primaryTitle)
                                }
                            }
                            .buttonStyle(CaramelGlossButtonStyle())
                            .disabled(isBusy)

                            if part.isExternal {
                                Button(action: onEject) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "eject.fill")
                                        Text("安全弹出")
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8.5)
                                }
                                .buttonStyle(CreamBevelButtonStyle())
                                .disabled(isBusy)

                                Button(action: onRename) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "pencil")
                                        Text("修改卷名")
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8.5)
                                }
                                .buttonStyle(CreamBevelButtonStyle())
                                .disabled(isBusy)

                                Spacer()

                                Button(action: onFormat) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "trash.fill")
                                        Text("格式化")
                                    }
                                }
                                .buttonStyle(RubyGlossButtonStyle())
                                .disabled(isBusy)
                            } else if part.isMounted {
                                Button(action: onCopyPath) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "doc.on.doc")
                                        Text("复制路径")
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8.5)
                                }
                                .buttonStyle(CreamBevelButtonStyle())
                            }
                        }

                        if part.isExternal && part.isMounted {
                            Button(action: onCopyPath) {
                                HStack(spacing: 4) {
                                    Image(systemName: "link")
                                    Text("复制挂载路径：\(part.mountPoint)")
                                }
                                .font(.system(size: 11.5))
                                .foregroundStyle(Theme.textSecondary)
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 2)
                        }
                    }
                }
                .padding(22)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.99, blue: 0.96), Color(red: 0.97, green: 0.94, blue: 0.89)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .transition(.opacity.combined(with: .offset(y: 10)))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.cardBorder, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.16), radius: 6, y: 3)
            }
            .padding(24)
        }
    }
}

// MARK: - 弹窗（格式化 / 改名 / 驱动诊断）

final class FormatFormState: ObservableObject {
    @Published var volumeName: String
    @Published var selectedFormat: FormatTarget = .exfat
    init(initialName: String) { self.volumeName = initialName }
}

struct FormatSheetView: View {
    let part: PartitionItem
    let onConfirm: (FormatTarget, String) -> Void
    @ObservedObject private var form: FormatFormState
    @Environment(\.dismiss) private var dismiss

    init(part: PartitionItem, onConfirm: @escaping (FormatTarget, String) -> Void) {
        self.part = part
        self.onConfirm = onConfirm
        self.form = FormatFormState(initialName: part.volumeName)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.red.opacity(0.12))
                    .frame(width: 40, height: 40)
                    .overlay(Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red))
                VStack(alignment: .leading, spacing: 2) {
                    Text("格式化外置分区「\(part.volumeName)」")
                        .font(.system(size: 16, weight: .bold))
                    Text("\(part.deviceNode) · \(part.sizeHuman) · 当前格式 \(part.fsDisplay)")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }

            Text("⚠️ 警告：格式化将永久抹掉该分区上的所有文件，且无法撤销。")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.red)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text("新卷名称").font(.system(size: 12.5, weight: .semibold))
                TextField("例如：I-DISK", text: $form.volumeName).textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("目标文件系统格式").font(.system(size: 12.5, weight: .semibold))
                Picker("", selection: $form.selectedFormat) {
                    ForEach(FormatTarget.allCases) { fmt in
                        Text(fmt.displayName).tag(fmt)
                    }
                }
                .labelsHidden()
                .pickerStyle(.radioGroup)
            }

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("确认抹掉并格式化") {
                    onConfirm(form.selectedFormat, form.volumeName)
                }
                .buttonStyle(RubyGlossButtonStyle())
            }
        }
        .padding(22)
        .frame(width: 440)
    }
}

final class RenameFormState: ObservableObject {
    @Published var name: String
    init(initialName: String) { self.name = initialName }
}

struct RenameSheetView: View {
    let part: PartitionItem
    let onConfirm: (String) -> Void
    @ObservedObject private var form: RenameFormState
    @Environment(\.dismiss) private var dismiss

    init(part: PartitionItem, onConfirm: @escaping (String) -> Void) {
        self.part = part
        self.onConfirm = onConfirm
        self.form = RenameFormState(initialName: part.volumeName)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("修改卷名").font(.system(size: 16, weight: .bold))
            Text("设备：\(part.deviceNode)（\(part.fsDisplay)）")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            TextField("输入新名称", text: $form.name).textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("保存") { onConfirm(form.name) }
                    .buttonStyle(CaramelGlossButtonStyle())
                    .disabled(form.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(22)
        .frame(width: 360)
    }
}

struct DoctorSheetView: View {
    let drivers: DriverReport
    let onCopy: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("系统驱动与环境诊断").font(.system(size: 18, weight: .bold))
                    Text("FAT32 / ExFAT / APFS / HFS+ 原生可写；NTFS / ext4 需开源驱动支持")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("完成") { dismiss() }.keyboardShortcut(.cancelAction)
            }

            VStack(spacing: 8) {
                DriverRow(name: "Homebrew 包管理器", ready: drivers.brewPath != nil, detail: drivers.brewPath ?? "未安装")
                DriverRow(
                    name: "FUSE-T（免内核扩展，推荐）",
                    ready: drivers.hasFuseT,
                    detail: drivers.hasFuseT ? (drivers.usingFuseTForNTFS ? "已就绪（当前启用）" : "已就绪") : "未安装"
                )
                DriverRow(
                    name: "macFUSE（内核扩展备选）",
                    ready: drivers.isMacFuseLoaded,
                    detail: drivers.hasMacFuse ? (drivers.isMacFuseLoaded ? "已加载" : (drivers.usingFuseTForNTFS ? "未加载（已改用 FUSE-T）" : "已安装，内核扩展未加载")) : "未安装"
                )
                DriverRow(
                    name: "ntfs-3g（NTFS 写入）",
                    ready: drivers.effectiveNTFS3GPath != nil,
                    detail: drivers.usingFuseTForNTFS ? "FUSE-T 适配版已就绪" : (drivers.ntfs3gPath ?? "未安装")
                )
                DriverRow(name: "fuse-ext2 / ext4fuse（Linux ext）", ready: drivers.fuseExt2Path != nil || drivers.ext4fusePath != nil, detail: drivers.fuseExt2Path ?? drivers.ext4fusePath ?? "未安装")
            }
            .padding(14)
            .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.black.opacity(0.1), lineWidth: 1))

            if !drivers.canWriteNTFS {
                VStack(alignment: .leading, spacing: 8) {
                    Text(drivers.brewPath != nil ? "已检测到 Homebrew，可一键在终端自动安装：" : "安装 NTFS 写入驱动：")
                        .font(.system(size: 12.5, weight: .semibold))
                    let installCmd = "brew install --cask macfuse && brew tap gromgit/homebrew-fuse && brew trust gromgit/fuse && brew install ntfs-3g-mac"
                    HStack(spacing: 8) {
                        Text(installCmd)
                            .font(.system(size: 11.5, design: .monospaced))
                            .lineLimit(2)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("复制") { onCopy(installCmd) }
                            .buttonStyle(CreamBevelButtonStyle())
                            .padding(.horizontal, 4)
                        if drivers.brewPath != nil {
                            Button("一键安装") {
                                DiskService.openTerminalAndRun(installCmd)
                            }
                            .buttonStyle(CaramelGlossButtonStyle())
                        } else if let url = URL(string: "https://macfuse.github.io") {
                            Button("下载 macFUSE") {
                                NSWorkspace.shared.open(url)
                            }
                            .buttonStyle(CaramelGlossButtonStyle())
                        }
                    }
                    .padding(10)
                    .background(Color.black.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
        .padding(22)
        .frame(width: 520)
    }
}

struct NTFSTroubleSheetView: View {
    let info: NTFSTroubleInfo
    let drivers: DriverReport
    let onOpenReadOnly: () -> Void
    let onRunInTerminal: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.orange.opacity(0.14))
                    .frame(width: 40, height: 40)
                    .overlay(Image(systemName: "wrench.and.screwdriver.fill").foregroundStyle(.orange))
                VStack(alignment: .leading, spacing: 2) {
                    Text("NTFS 无法直接写入：「\(info.part.volumeName)」")
                        .font(.system(size: 16, weight: .bold))
                    Text(info.part.deviceNode)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                if drivers.hasMacFuse && !drivers.isMacFuseLoaded && !drivers.usingFuseTForNTFS {
                    Label("原因：macFUSE 内核扩展尚未加载", systemImage: "cpu")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.orange)
                    Text("Apple Silicon Mac 默认禁止加载第三方内核扩展。建议安装免内核扩展的 FUSE-T，或在恢复模式中允许 macFUSE 内核扩展。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                if info.isPermissionDenied {
                    Label("隐私权限检查（Operation not permitted）", systemImage: "lock.shield.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text("macOS 默认禁止桌面软件直接读写 /dev/disk 裸设备。请前往「系统设置 → 隐私与安全性 → 完全磁盘访问权限」开启 I disk，或点击右侧「终端修复挂载」（使用 FUSE-T 免内核扩展直接挂载）。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                if info.isUnsafeState {
                    Label("Windows 未安全关机 / 休眠锁定标记", systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text("若磁盘曾开启 Windows 快速启动或未安全弹出，点击「终端修复挂载」会自动运行 ntfsfix -d 清除锁定标记并挂载。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            HStack(spacing: 8) {
                Button("先只读打开") {
                    onOpenReadOnly()
                    dismiss()
                }
                .buttonStyle(CreamBevelButtonStyle())
                .padding(.horizontal, 4)

                if info.isPermissionDenied,
                   let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
                    Button("打开权限设置") {
                        NSWorkspace.shared.open(url)
                    }
                    .buttonStyle(CreamBevelButtonStyle())
                    .padding(.horizontal, 4)
                }

                Spacer()

                Button("关闭") { dismiss() }
                    .keyboardShortcut(.cancelAction)

                Button("终端修复挂载") {
                    onRunInTerminal()
                    dismiss()
                }
                .buttonStyle(CaramelGlossButtonStyle())
            }
        }
        .padding(22)
        .frame(width: 540)
    }
}

struct DriverRow: View {
    let name: String
    let ready: Bool
    let detail: String

    var body: some View {
        HStack {
            Image(systemName: ready ? "checkmark.circle.fill" : "minus.circle")
                .foregroundStyle(ready ? Theme.statusReady : .secondary)
            Text(name).font(.system(size: 13, weight: .medium))
            Spacer()
            Text(detail).font(.system(size: 11.5, design: .monospaced)).foregroundStyle(.secondary)
        }
    }
}

// MARK: - 主窗口（两段式平滑展开：胡桃木置物台 <-> 详情操作台）

final class ShelfSelectionState: ObservableObject {
    @Published var activeID: String? = nil
    @Published var isExpanded: Bool = false
    var sourceIconCenters: [String: CGPoint] = [:]
    var sourceTitleCenters: [String: CGPoint] = [:]
    @Published var targetIconCenter: CGPoint = CGPoint(x: 94, y: 94)
    @Published var targetTitleCenter: CGPoint = CGPoint(x: 205, y: 74)
}

struct ContentView: View {
    @ObservedObject var vm = AppViewModel.shared
    @ObservedObject private var nav = ShelfSelectionState()

    private var activePart: PartitionItem? {
        guard let id = nav.activeID else { return nil }
        return vm.partitions.first(where: { $0.identifier == id })
    }

    private func openDetail(for part: PartitionItem) {
        nav.activeID = part.identifier
        nav.isExpanded = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
            withAnimation(.spring(response: 0.48, dampingFraction: 0.72)) {
                nav.isExpanded = true
            }
        }
    }

    private func closeDetail() {
        let closingID = nav.activeID
        withAnimation(.spring(response: 0.48, dampingFraction: 0.72)) {
            nav.isExpanded = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) {
            if !nav.isExpanded && nav.activeID == closingID {
                nav.activeID = nil
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            PaperTextureBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // 胡桃木书房横梁导航栏
                ZStack {
                    LinearGradient(
                        colors: [Theme.navTop, Theme.navMid, Theme.navBot],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    VStack(spacing: 0) {
                        Rectangle().fill(Color.white.opacity(0.20)).frame(height: 1)
                        LinearGradient(
                            colors: [Color.white.opacity(0.14), Color.white.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 26)
                        Spacer()
                        Rectangle().fill(Color.black.opacity(0.55)).frame(height: 1)
                    }

                    HStack(spacing: 12) {
                        if nav.isExpanded, activePart != nil {
                            Button {
                                closeDetail()
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "chevron.left")
                                    Text("置物台")
                                }
                            }
                            .buttonStyle(WoodNavButtonStyle())
                            .transition(.opacity.combined(with: .offset(x: -8)))
                        } else {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(LinearGradient(colors: [Color(red: 0.98, green: 0.95, blue: 0.89), Color(red: 0.84, green: 0.76, blue: 0.64)], startPoint: .top, endPoint: .bottom))
                                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color(red: 0.76, green: 0.63, blue: 0.44), lineWidth: 1))
                                Image(systemName: "externaldrive.fill.badge.checkmark")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color(red: 0.40, green: 0.24, blue: 0.12))
                            }
                            .frame(width: 32, height: 32)
                            .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text(nav.isExpanded ? (activePart?.volumeName ?? "I disk") : "I disk")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Color(red: 1.0, green: 0.97, blue: 0.92))
                                .shadow(color: .black.opacity(0.7), radius: 0, y: -1)
                            Text(nav.isExpanded ? "磁盘详情与操作台" : "点击置物台上的硬盘查看详情与操作")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color(red: 0.96, green: 0.89, blue: 0.78).opacity(0.85))
                                .shadow(color: .black.opacity(0.5), radius: 0, y: -1)
                        }

                        Spacer()

                        Button {
                            vm.showDoctor = true
                        } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(vm.drivers.canWriteNTFS ? Color(red: 0.34, green: 0.90, blue: 0.46) : Color(red: 0.98, green: 0.72, blue: 0.22))
                                    .frame(width: 7, height: 7)
                                Text("驱动诊断")
                            }
                        }
                        .buttonStyle(WoodNavButtonStyle())

                        Button {
                            vm.refresh()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.clockwise")
                                Text("刷新")
                            }
                        }
                        .buttonStyle(WoodNavButtonStyle())
                        .disabled(vm.isLoading)
                    }
                    .padding(.horizontal, 20)
                }
                .frame(height: 60)

                // 两界面平滑切换区（显式 Hero 坐标飞行层：进入与退出 100% 必定动画并带物理回弹）
                ZStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            ShelfSectionView(
                                title: "外置存储置物架",
                                subtitle: "点击物件展开读写 · 改名 · 格式化",
                                parts: vm.externalPartitions,
                                hiddenID: nav.activeID,
                                emptyHint: "架子上暂时没有外置 U 盘或移动硬盘",
                                onPositionUpdate: { id, iconPt, titlePt in
                                    nav.sourceIconCenters[id] = iconPt
                                    nav.sourceTitleCenters[id] = titlePt
                                },
                                onSelect: { part in openDetail(for: part) }
                            )

                            if !vm.internalPartitions.isEmpty {
                                ShelfSectionView(
                                    title: "系统内置磁盘架",
                                    subtitle: "只读查看与打开 · 已锁定高危操作",
                                    parts: vm.internalPartitions,
                                    hiddenID: nav.activeID,
                                    emptyHint: "",
                                    onPositionUpdate: { id, iconPt, titlePt in
                                        nav.sourceIconCenters[id] = iconPt
                                        nav.sourceTitleCenters[id] = titlePt
                                    },
                                    onSelect: { part in openDetail(for: part) }
                                )
                            }
                        }
                        .padding(22)
                    }
                    .opacity(nav.isExpanded ? 0 : 1)
                    .allowsHitTesting(!nav.isExpanded)

                    if let part = activePart {
                        DriveDetailView(
                            part: part,
                            drivers: vm.drivers,
                            isBusy: vm.busyID == part.identifier,
                            isExpanded: nav.isExpanded,
                            onTargetIcon: { pt in nav.targetIconCenter = pt },
                            onTargetTitle: { pt in nav.targetTitleCenter = pt },
                            onOpen: { vm.openPartition(part) },
                            onEject: {
                                vm.ejectPartition(part)
                                closeDetail()
                            },
                            onRename: { vm.renameTargetPart = part },
                            onFormat: { vm.formatTargetPart = part },
                            onCopyPath: {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(part.mountPoint, forType: .string)
                                vm.showToast("已复制挂载路径：\(part.mountPoint)")
                            }
                        )
                        .opacity(nav.isExpanded ? 1 : 0)
                        .offset(y: nav.isExpanded ? 0 : 14)
                        .allowsHitTesting(nav.isExpanded)
                        .zIndex(2)

                        // 独立 Hero 图标与名字飞行层（全程不透明、不虚化、直接放大飞跃并带物理回弹）
                        let srcIcon = nav.sourceIconCenters[part.identifier] ?? nav.targetIconCenter
                        let srcTitle = nav.sourceTitleCenters[part.identifier] ?? nav.targetTitleCenter

                        DriveObjectGraphic(part: part, size: 96)
                            .scaleEffect(nav.isExpanded ? 1.0 : (78.0 / 96.0))
                            .shadow(color: .black.opacity(0.26), radius: nav.isExpanded ? 8 : 4, y: nav.isExpanded ? 4 : 3)
                            .position(nav.isExpanded ? nav.targetIconCenter : srcIcon)
                            .allowsHitTesting(false)
                            .zIndex(5)

                        Text(part.volumeName)
                            .font(.system(size: nav.isExpanded ? 19 : 13, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .fixedSize()
                            .position(nav.isExpanded ? nav.targetTitleCenter : srcTitle)
                            .allowsHitTesting(false)
                            .zIndex(6)
                    }
                }
                .coordinateSpace(name: "stage")
            }

            // 悬浮提示条
            if let toast = vm.toast {
                HStack(spacing: 8) {
                    Image(systemName: toast.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .foregroundStyle(toast.isError ? Color.red : Color(red: 0.35, green: 0.92, blue: 0.48))
                    Text(toast.text)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Capsule().fill(Color(red: 0.18, green: 0.12, blue: 0.08).opacity(0.92)))
                .overlay(Capsule().strokeBorder(Color(red: 0.85, green: 0.72, blue: 0.54).opacity(0.4), lineWidth: 1))
                .shadow(color: .black.opacity(0.32), radius: 8, y: 4)
                .padding(.bottom, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(minWidth: 720, minHeight: 540)
        .sheet(isPresented: $vm.showDoctor) {
            DoctorSheetView(drivers: vm.drivers) { cmd in
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(cmd, forType: .string)
                vm.showToast("已复制安装命令到剪贴板")
            }
        }
        .sheet(item: $vm.ntfsTrouble) { info in
            NTFSTroubleSheetView(
                info: info,
                drivers: vm.drivers,
                onOpenReadOnly: {
                    vm.openPartitionReadOnly(info.part)
                },
                onRunInTerminal: {
                    let cmd = DiskService.buildNTFSRepairAndMountCommand(part: info.part, drivers: vm.drivers)
                    let res = DiskService.openTerminalAndRun(cmd)
                    if res.ok {
                        vm.showToast("已在终端启动修复并挂载，完成后将自动打开 Finder")
                    } else {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(cmd, forType: .string)
                        vm.showToast("无法自动打开终端，已将命令复制到剪贴板：\(res.error)", isError: true)
                    }
                }
            )
        }
        .sheet(item: $vm.formatTargetPart) { part in
            FormatSheetView(part: part) { fmt, newName in
                vm.formatPartition(part, format: fmt, newName: newName)
            }
        }
        .sheet(item: $vm.renameTargetPart) { part in
            RenameSheetView(part: part) { newName in
                vm.renamePartition(part, to: newName)
            }
        }
    }
}

// MARK: - 顶部菜单栏面板（胡桃木暖色书房风格）

struct MenuBarContentView: View {
    @ObservedObject var vm = AppViewModel.shared
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(colors: [Theme.navTop, Theme.navBot], startPoint: .top, endPoint: .bottom)
                HStack(spacing: 8) {
                    Image(systemName: "externaldrive.fill.badge.checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(red: 1.0, green: 0.96, blue: 0.88))
                    Text("I disk")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(red: 1.0, green: 0.97, blue: 0.92))
                        .shadow(color: .black.opacity(0.65), radius: 0, y: -1)
                    Text("\(vm.partitions.count)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(Color.black.opacity(0.30), in: Capsule())
                    Spacer()
                    Button {
                        vm.refresh()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .buttonStyle(WoodNavButtonStyle())
                    .disabled(vm.isLoading)
                }
                .padding(.horizontal, 12)
            }
            .frame(height: 44)

            ZStack {
                PaperTextureBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("外置存储 (\(vm.externalPartitions.count))")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.textSecondary)

                        if vm.externalPartitions.isEmpty {
                            Text("暂未插入外置 U 盘")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(Color.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Theme.cardBorder, lineWidth: 1))
                        } else {
                            ForEach(vm.externalPartitions) { part in
                                MenuBarDiskRow(part: part, vm: vm)
                            }
                        }

                        if !vm.internalPartitions.isEmpty {
                            Text("系统内置 (\(vm.internalPartitions.count))")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.top, 2)

                            ForEach(vm.internalPartitions) { part in
                                MenuBarDiskRow(part: part, vm: vm)
                            }
                        }
                    }
                    .padding(12)
                }
                .frame(maxHeight: 330)
            }

            EtchedDivider()

            HStack {
                Button {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                } label: {
                    Text("打开置物台")
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                }
                .buttonStyle(CreamBevelButtonStyle())

                Spacer()

                Button("驱动诊断") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                    vm.showDoctor = true
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)

                Text("·").foregroundStyle(Theme.cardBorder)

                Button("退出") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(red: 0.93, green: 0.89, blue: 0.82))
        }
        .frame(width: 360)
    }
}

struct MenuBarDiskRow: View {
    let part: PartitionItem
    @ObservedObject var vm: AppViewModel

    var body: some View {
        HStack(spacing: 9) {
            DriveObjectGraphic(part: part, size: 32)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(part.volumeName)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Circle()
                        .fill(part.isMounted ? (part.isExternal ? (part.isWritable ? Theme.statusReady : Theme.statusReadOnly) : Color.gray) : Color.gray.opacity(0.5))
                        .frame(width: 6, height: 6)
                }
                Text("\(part.fsDisplay) · \(part.sizeHuman)")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if part.isExternal {
                Button("打开") {
                    vm.openPartition(part)
                }
                .buttonStyle(CaramelGlossButtonStyle())
                .disabled(vm.busyID == part.identifier)

                Button {
                    vm.ejectPartition(part)
                } label: {
                    Image(systemName: "eject.fill")
                        .font(.system(size: 11))
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(CreamBevelButtonStyle())
                .disabled(vm.busyID == part.identifier)
            } else {
                Button {
                    vm.openPartition(part)
                } label: {
                    Text("打开")
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                }
                .buttonStyle(CreamBevelButtonStyle())
                .disabled(vm.busyID == part.identifier)
            }
        }
        .padding(9)
        .background(Color(red: 1.0, green: 0.99, blue: 0.96), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Theme.cardBorder, lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 1.5, y: 1)
    }
}

@main
struct IDiskApp: App {
    var body: some Scene {
        Window("I disk", id: "main") {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 740, height: 560)

        MenuBarExtra("I disk", systemImage: "externaldrive.fill.badge.checkmark") {
            MenuBarContentView()
        }
        .menuBarExtraStyle(.window)
    }
}
