import AppKit
import Foundation
import SwiftUI

// MARK: - iPhone 4 / iOS 6 经典拟物纹理与通用控件

struct PinstripeBackground: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.pinstripeBase))
            var x: CGFloat = 0
            while x < size.width {
                ctx.fill(
                    Path(CGRect(x: x, y: 0, width: 1.5, height: size.height)),
                    with: .color(Theme.pinstripeLine)
                )
                x += 5
            }
        }
    }
}

struct EtchedDivider: View {
    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color.black.opacity(0.12)).frame(height: 1)
            Rectangle().fill(Color.white.opacity(0.85)).frame(height: 1)
        }
    }
}

struct GlossyNavButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.6), radius: 0, y: -1)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: configuration.isPressed
                                    ? [Color(red: 0.16, green: 0.25, blue: 0.37), Color(red: 0.24, green: 0.36, blue: 0.52)]
                                    : [Color(red: 0.42, green: 0.54, blue: 0.70), Color(red: 0.22, green: 0.34, blue: 0.49)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    // 顶部高光玻璃
                    VStack(spacing: 0) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.white.opacity(configuration.isPressed ? 0.06 : 0.22))
                            .frame(height: 13)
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
            .shadow(color: .white.opacity(0.28), radius: 0, y: 1)
    }
}

struct GlossyBlueButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .bold))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 0, y: -1)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: configuration.isPressed
                                    ? [Color(red: 0.12, green: 0.33, blue: 0.68), Color(red: 0.20, green: 0.48, blue: 0.86)]
                                    : [Color(red: 0.32, green: 0.62, blue: 0.98), Color(red: 0.11, green: 0.38, blue: 0.82)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    VStack(spacing: 0) {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.48), Color.white.opacity(0.08)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: 14)
                            .padding(.horizontal, 1)
                            .padding(.top, 1)
                        Spacer()
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color(red: 0.08, green: 0.26, blue: 0.58), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1)
    }
}

struct SilverBevelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(Color(red: 0.18, green: 0.21, blue: 0.26))
            .shadow(color: .white.opacity(0.8), radius: 0, y: 1)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: configuration.isPressed
                                ? [Color(white: 0.80), Color(white: 0.90)]
                                : [Color(white: 0.99), Color(white: 0.86)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color(white: 0.62), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.10), radius: 1, y: 1)
    }
}

struct SkeuoBadge: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
                .shadow(color: color.opacity(0.5), radius: 2)
            Text(text)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [Color.white, Color(white: 0.93)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            Capsule()
                .strokeBorder(color.opacity(0.35), lineWidth: 1)
        )
    }
}

struct AquaProgressBar: View {
    let ratio: Double
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                // 凹陷玻璃槽底
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.78), Color(white: 0.91)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Color.black.opacity(0.22), lineWidth: 1)
                    )

                // 高光液体填充条
                let fillWidth = max(geo.size.width * ratio, 6)
                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.85), tint],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.white.opacity(0.42))
                        .frame(height: 4)
                        .padding(.horizontal, 1)
                        .padding(.top, 1)
                }
                .frame(width: fillWidth)
                .padding(1)
            }
        }
        .frame(height: 11)
    }
}

// MARK: - 拟物风磁盘卡片

final class HoverState: ObservableObject {
    @Published var isHovered = false
}

struct DiskCardView: View {
    let part: PartitionItem
    let drivers: DriverReport
    let isBusy: Bool
    let onOpen: () -> Void
    let onEject: () -> Void
    let onRename: () -> Void
    let onFormat: () -> Void
    let onCopyPath: () -> Void

    @ObservedObject private var hover = HoverState()

    private var statusBadge: (String, Color) {
        if part.isMounted {
            if !part.isExternal {
                return ("系统盘", Color(white: 0.42))
            }
            return part.isWritable ? ("可读写", Theme.statusReady) : ("只读", Theme.statusReadOnly)
        }
        return ("未挂载", Color(white: 0.48))
    }

    private var primaryTitle: String {
        if part.isMounted && (part.isWritable || !part.isExternal) {
            return "打开"
        }
        if part.fsCategory == .ntfs && !drivers.canWriteNTFS {
            return "装驱动"
        }
        if part.fsCategory == .linuxExt && !drivers.canReadExt {
            return "装驱动"
        }
        return "读写打开"
    }

    private var barTint: Color {
        guard let ratio = part.usedRatio else { return Theme.brandAccent }
        if ratio > 0.9 { return Color(red: 0.85, green: 0.22, blue: 0.20) }
        if ratio > 0.78 { return Theme.statusReadOnly }
        return Theme.brandAccent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 14) {
                // 拟物金属质感小硬盘图标块
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.94), Color(white: 0.78)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(Color(white: 0.58), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                    Image(systemName: part.isExternal ? "externaldrive.fill" : "internaldrive.fill")
                        .font(.system(size: 21, weight: .medium))
                        .foregroundStyle(
                            LinearGradient(
                                colors: part.isExternal
                                    ? [Color(red: 0.25, green: 0.50, blue: 0.88), Color(red: 0.14, green: 0.34, blue: 0.68)]
                                    : [Color(white: 0.45), Color(white: 0.28)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: .white.opacity(0.75), radius: 0, y: 1)
                }
                .frame(width: 48, height: 48)

                // 信息区
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(part.volumeName)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color(white: 0.14))
                            .lineLimit(1)
                        SkeuoBadge(text: statusBadge.0, color: statusBadge.1)
                    }

                    HStack(spacing: 6) {
                        Text(part.fsDisplay)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(white: 0.28))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(white: 0.91), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Color(white: 0.78), lineWidth: 1))
                        Text("·")
                        Text(part.sizeHuman)
                        Text("·")
                        Text(part.protocolName)
                        Text("·")
                        Text(part.identifier)
                            .font(.system(size: 11, design: .monospaced))
                    }
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color(white: 0.38))
                    .lineLimit(1)
                }

                Spacer(minLength: 10)

                // 右侧拟物立体按钮组
                HStack(spacing: 7) {
                    if part.isExternal {
                        Button(action: onOpen) {
                            HStack(spacing: 5) {
                                if isBusy {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Image(systemName: "folder.fill").font(.system(size: 11))
                                }
                                Text(primaryTitle)
                            }
                        }
                        .buttonStyle(GlossyBlueButtonStyle())
                        .disabled(isBusy)

                        Button(action: onEject) {
                            Image(systemName: "eject.fill")
                                .font(.system(size: 11.5))
                                .frame(width: 32, height: 29)
                        }
                        .buttonStyle(SilverBevelButtonStyle())
                        .help("安全弹出 U 盘")
                        .disabled(isBusy)

                        Menu {
                            Button("修改卷名…", action: onRename)
                            Button("一键格式化…", role: .destructive, action: onFormat)
                            if part.isMounted {
                                Divider()
                                Button("复制挂载路径", action: onCopyPath)
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color(white: 0.25))
                                .frame(width: 30, height: 29)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(LinearGradient(colors: [Color.white, Color(white: 0.86)], startPoint: .top, endPoint: .bottom))
                                )
                                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color(white: 0.62), lineWidth: 1))
                        }
                        .menuStyle(.borderlessButton)
                        .menuIndicator(.hidden)
                        .frame(width: 30, height: 29)
                        .disabled(isBusy)
                    } else {
                        Button(action: onOpen) {
                            HStack(spacing: 5) {
                                Image(systemName: "folder.fill").font(.system(size: 11))
                                Text(primaryTitle)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6.5)
                        }
                        .buttonStyle(SilverBevelButtonStyle())
                        .disabled(isBusy)
                    }
                }
            }

            if let ratio = part.usedRatio, let space = part.spaceSummary {
                EtchedDivider()
                VStack(alignment: .leading, spacing: 5) {
                    AquaProgressBar(ratio: ratio, tint: barTint)
                    HStack {
                        Text(space)
                        Spacer()
                        if part.isMounted {
                            Text(part.mountPoint)
                                .font(.system(size: 10.5, design: .monospaced))
                                .lineLimit(1)
                        }
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(white: 0.40))
                }
            } else if part.isMounted {
                EtchedDivider()
                Text(part.mountPoint)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Color(white: 0.42))
                    .lineLimit(1)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white, Color(red: 0.96, green: 0.97, blue: 0.98)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(hover.isHovered ? Theme.brandAccent.opacity(0.6) : Theme.cardBorder, lineWidth: 1)
        )
        .shadow(color: .black.opacity(hover.isHovered ? 0.22 : 0.14), radius: hover.isHovered ? 5 : 3, y: 2)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                hover.isHovered = hovering
            }
        }
    }
}

struct SectionHeaderView: View {
    let title: String
    let count: Int
    let subtitle: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.system(size: 13.5, weight: .bold))
                .foregroundStyle(Color(red: 0.26, green: 0.30, blue: 0.38))
                .shadow(color: .white.opacity(0.85), radius: 0, y: 1)
            Text("\(count)")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color(red: 0.28, green: 0.34, blue: 0.44))
                .padding(.horizontal, 7)
                .padding(.vertical, 1.5)
                .background(Color.white.opacity(0.75), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.black.opacity(0.15), lineWidth: 1))
            Spacer()
            Text(subtitle)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color(red: 0.36, green: 0.40, blue: 0.48))
                .shadow(color: .white.opacity(0.85), radius: 0, y: 1)
        }
        .padding(.horizontal, 2)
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
                .buttonStyle(.borderedProminent)
                .tint(.red)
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
                    .buttonStyle(GlossyBlueButtonStyle())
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
                DriverRow(name: "macFUSE（NTFS 驱动依赖）", ready: drivers.hasMacFuse, detail: drivers.hasMacFuse ? "已就绪" : "未安装")
                DriverRow(name: "FUSE-T（可选用户态后端）", ready: drivers.hasFuseT, detail: drivers.hasFuseT ? "已就绪" : "未安装")
                DriverRow(name: "ntfs-3g（NTFS 写入）", ready: drivers.ntfs3gPath != nil, detail: drivers.ntfs3gPath ?? "未安装")
                DriverRow(name: "fuse-ext2 / ext4fuse（Linux ext）", ready: drivers.fuseExt2Path != nil || drivers.ext4fusePath != nil, detail: drivers.fuseExt2Path ?? drivers.ext4fusePath ?? "未安装")
            }
            .padding(14)
            .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.black.opacity(0.1), lineWidth: 1))

            if !drivers.canWriteNTFS {
                VStack(alignment: .leading, spacing: 8) {
                    Text("一键安装 NTFS 写入驱动（在终端运行）：")
                        .font(.system(size: 12.5, weight: .semibold))
                    let installCmd = "brew install --cask macfuse && brew tap gromgit/homebrew-fuse && brew trust gromgit/fuse && brew install ntfs-3g-mac"
                    HStack {
                        Text(installCmd)
                            .font(.system(size: 11.5, design: .monospaced))
                            .lineLimit(2)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("复制命令") { onCopy(installCmd) }
                            .buttonStyle(GlossyBlueButtonStyle())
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

// MARK: - 主窗口（经典 iPhone 4 钢蓝高光导航栏 + 条纹底）

struct ContentView: View {
    @ObservedObject var vm = AppViewModel.shared

    var body: some View {
        ZStack(alignment: .bottom) {
            PinstripeBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // iPhone 4 / iOS 6 经典高光玻璃钢蓝导航栏
                ZStack {
                    LinearGradient(
                        colors: [Theme.navTop, Theme.navMid, Theme.navBot],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(Color.white.opacity(0.28))
                            .frame(height: 1)
                        LinearGradient(
                            colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 28)
                        Spacer()
                        Rectangle()
                            .fill(Color.black.opacity(0.45))
                            .frame(height: 1)
                    }

                    HStack(spacing: 12) {
                        // 左侧微缩拟物硬盘徽章
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(LinearGradient(colors: [Color(white: 0.92), Color(white: 0.72)], startPoint: .top, endPoint: .bottom))
                                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.black.opacity(0.4), lineWidth: 1))
                            Image(systemName: "externaldrive.fill.badge.checkmark")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color(red: 0.16, green: 0.30, blue: 0.48))
                        }
                        .frame(width: 32, height: 32)
                        .shadow(color: .black.opacity(0.35), radius: 2, y: 1)

                        VStack(alignment: .leading, spacing: 1) {
                            Text("I disk")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.65), radius: 0, y: -1)
                            Text("macOS 经典拟物磁盘管理")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.82))
                                .shadow(color: .black.opacity(0.5), radius: 0, y: -1)
                        }

                        Spacer()

                        Button {
                            vm.showDoctor = true
                        } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(vm.drivers.canWriteNTFS ? Color(red: 0.32, green: 0.92, blue: 0.48) : Color(red: 0.98, green: 0.72, blue: 0.22))
                                    .frame(width: 7, height: 7)
                                Text("驱动诊断")
                            }
                        }
                        .buttonStyle(GlossyNavButtonStyle())

                        Button {
                            vm.refresh()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.clockwise")
                                Text("刷新")
                            }
                        }
                        .buttonStyle(GlossyNavButtonStyle())
                        .disabled(vm.isLoading)
                    }
                    .padding(.horizontal, 20)
                }
                .frame(height: 60)

                // 分区列表
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeaderView(
                                title: "外置存储设备",
                                count: vm.externalPartitions.count,
                                subtitle: "支持读写打开 · 改名 · 格式化 · 安全弹出"
                            )

                            if vm.externalPartitions.isEmpty {
                                HStack(spacing: 14) {
                                    Image(systemName: "externaldrive.badge.plus")
                                        .font(.system(size: 24))
                                        .foregroundStyle(Color(white: 0.42))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("暂未插入外置 U 盘或移动硬盘")
                                            .font(.system(size: 13.5, weight: .bold))
                                            .foregroundStyle(Color(white: 0.20))
                                        Text("插入后将自动识别，支持 FAT32 / ExFAT / APFS / HFS+ / NTFS / ext4")
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(Color(white: 0.44))
                                    }
                                    Spacer()
                                }
                                .padding(18)
                                .background(Color.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.cardBorder, lineWidth: 1))
                                .shadow(color: .black.opacity(0.10), radius: 2, y: 1)
                            } else {
                                ForEach(vm.externalPartitions) { part in
                                    DiskCardView(
                                        part: part,
                                        drivers: vm.drivers,
                                        isBusy: vm.busyID == part.identifier,
                                        onOpen: { vm.openPartition(part) },
                                        onEject: { vm.ejectPartition(part) },
                                        onRename: { vm.renameTargetPart = part },
                                        onFormat: { vm.formatTargetPart = part },
                                        onCopyPath: {
                                            NSPasteboard.general.clearContents()
                                            NSPasteboard.general.setString(part.mountPoint, forType: .string)
                                            vm.showToast("已复制挂载路径：\(part.mountPoint)")
                                        }
                                    )
                                }
                            }
                        }

                        if !vm.internalPartitions.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeaderView(
                                    title: "系统内置磁盘",
                                    count: vm.internalPartitions.count,
                                    subtitle: "已锁定高危操作"
                                )

                                ForEach(vm.internalPartitions) { part in
                                    DiskCardView(
                                        part: part,
                                        drivers: vm.drivers,
                                        isBusy: vm.busyID == part.identifier,
                                        onOpen: { vm.openPartition(part) },
                                        onEject: {},
                                        onRename: {},
                                        onFormat: {},
                                        onCopyPath: {}
                                    )
                                }
                            }
                        }
                    }
                    .padding(22)
                }
            }

            // 拟物风悬浮提示条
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
                .background(
                    Capsule().fill(Color.black.opacity(0.80))
                )
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
                .padding(.bottom, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(minWidth: 700, minHeight: 540)
        .sheet(isPresented: $vm.showDoctor) {
            DoctorSheetView(drivers: vm.drivers) { cmd in
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(cmd, forType: .string)
                vm.showToast("已复制安装命令到剪贴板")
            }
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

// MARK: - 顶部菜单栏面板（拟物风格分区分组显示）

struct MenuBarContentView: View {
    @ObservedObject var vm = AppViewModel.shared
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            // 迷你钢蓝导航栏
            ZStack {
                LinearGradient(colors: [Theme.navTop, Theme.navBot], startPoint: .top, endPoint: .bottom)
                HStack(spacing: 8) {
                    Image(systemName: "externaldrive.fill.badge.checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                    Text("I disk")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.6), radius: 0, y: -1)
                    Text("\(vm.partitions.count)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(Color.black.opacity(0.28), in: Capsule())
                    Spacer()
                    Button {
                        vm.refresh()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .buttonStyle(GlossyNavButtonStyle())
                    .disabled(vm.isLoading)
                }
                .padding(.horizontal, 12)
            }
            .frame(height: 42)

            ZStack {
                PinstripeBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("外置存储 (\(vm.externalPartitions.count))")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color(white: 0.30))
                            .shadow(color: .white.opacity(0.8), radius: 0, y: 1)

                        if vm.externalPartitions.isEmpty {
                            Text("暂未插入外置 U 盘")
                                .font(.system(size: 12))
                                .foregroundStyle(Color(white: 0.45))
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
                                .foregroundStyle(Color(white: 0.30))
                                .shadow(color: .white.opacity(0.8), radius: 0, y: 1)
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

            // 底部拉丝金属工具栏
            HStack {
                Button("打开主窗口") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                }
                .buttonStyle(SilverBevelButtonStyle())
                .controlSize(.small)

                Spacer()

                Button("驱动诊断") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                    vm.showDoctor = true
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Color(white: 0.25))

                Text("·").foregroundStyle(Color(white: 0.55))

                Button("退出") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Color(white: 0.25))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(LinearGradient(colors: [Color(white: 0.92), Color(white: 0.82)], startPoint: .top, endPoint: .bottom))
        }
        .frame(width: 360)
    }
}

struct MenuBarDiskRow: View {
    let part: PartitionItem
    @ObservedObject var vm: AppViewModel

    var body: some View {
        HStack(spacing: 9) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.94), Color(white: 0.80)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color(white: 0.62), lineWidth: 1))
                .frame(width: 30, height: 30)
                .overlay(
                    Image(systemName: part.isExternal ? "externaldrive.fill" : "internaldrive.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(part.isExternal ? Theme.brandAccent : Color(white: 0.38))
                )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(part.volumeName)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(Color(white: 0.15))
                        .lineLimit(1)
                    Circle()
                        .fill(part.isMounted ? (part.isExternal ? (part.isWritable ? Theme.statusReady : Theme.statusReadOnly) : Color.gray) : Color.gray.opacity(0.5))
                        .frame(width: 6, height: 6)
                }
                Text("\(part.fsDisplay) · \(part.sizeHuman)")
                    .font(.system(size: 11))
                    .foregroundStyle(Color(white: 0.42))
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if part.isExternal {
                Button("打开") {
                    vm.openPartition(part)
                }
                .buttonStyle(GlossyBlueButtonStyle())
                .disabled(vm.busyID == part.identifier)

                Button {
                    vm.ejectPartition(part)
                } label: {
                    Image(systemName: "eject.fill")
                        .font(.system(size: 11))
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(SilverBevelButtonStyle())
                .disabled(vm.busyID == part.identifier)
            } else {
                Button {
                    vm.openPartition(part)
                } label: {
                    Text("打开")
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                }
                .buttonStyle(SilverBevelButtonStyle())
                .disabled(vm.busyID == part.identifier)
            }
        }
        .padding(9)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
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
