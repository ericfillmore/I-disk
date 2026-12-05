import AppKit
import DiskArbitration
import Foundation
import SwiftUI

// MARK: - 数据模型

enum FSCategory: String {
    case nativeRW
    case ntfs
    case linuxExt
    case unknown
}

struct PartitionItem: Identifiable, Hashable {
    var id: String { identifier }
    let identifier: String
    let parentDisk: String
    let deviceNode: String
    let volumeName: String
    let fsType: String
    let fsDisplay: String
    let content: String
    let sizeBytes: Int64
    let mountPoint: String
    let isMounted: Bool
    let isWritable: Bool
    let protocolName: String

    var sizeHuman: String {
        ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file)
    }

    var fsCategory: FSCategory {
        let fs = fsType.lowercased()
        let disp = fsDisplay.lowercased()
        let cont = content.lowercased()
        let nativeSet: Set<String> = [
            "apfs", "hfs", "exfat", "msdos", "ms-dos",
            "ms-dos fat32", "ms-dos fat16", "ms-dos fat12", "fat32", "fat16"
        ]
        if nativeSet.contains(fs) || nativeSet.contains(disp) {
            return .nativeRW
        }
        if fs.contains("ntfs") || disp.contains("ntfs") || cont.contains("windows_ntfs") {
            return .ntfs
        }
        if fs.contains("ext2") || fs.contains("ext3") || fs.contains("ext4")
            || disp.contains("ext2") || disp.contains("ext3") || disp.contains("ext4")
            || cont.contains("linux") {
            return .linuxExt
        }
        return .unknown
    }

    var accentColor: Color {
        switch fsCategory {
        case .nativeRW:
            return fsType.lowercased().contains("apfs") || fsType.lowercased().contains("hfs") ? .purple : .blue
        case .ntfs:
            return .orange
        case .linuxExt:
            return .teal
        case .unknown:
            return .gray
        }
    }
}

struct DriverReport {
    let hasFuseT: Bool
    let hasMacFuse: Bool
    let ntfs3gPath: String?
    let fuseExt2Path: String?
    let ext4fusePath: String?
    let brewPath: String?

    var hasAnyFuse: Bool { hasFuseT || hasMacFuse }
    var canWriteNTFS: Bool { hasAnyFuse && ntfs3gPath != nil }
    var canWriteExt: Bool { hasAnyFuse && fuseExt2Path != nil }
    var canReadExt: Bool { hasAnyFuse && (fuseExt2Path != nil || ext4fusePath != nil) }
}

struct ToastMessage: Equatable {
    let text: String
    let isError: Bool
}

// MARK: - 系统磁盘与驱动服务

enum DiskService {
    private static let ignoredContents: Set<String> = [
        "EFI", "Apple_APFS_ISC", "Apple_APFS_Recovery", "Apple_Boot",
        "Apple_KernelCoreDump", "Microsoft Reserved"
    ]

    private static let extraBinPaths = [
        "/opt/homebrew/bin", "/opt/homebrew/sbin",
        "/usr/local/bin", "/usr/local/sbin", "/usr/bin", "/bin"
    ]

    static func findExecutable(_ name: String) -> String? {
        let fm = FileManager.default
        for dir in extraBinPaths {
            let full = (dir as NSString).appendingPathComponent(name)
            if fm.isExecutableFile(atPath: full) {
                return full
            }
        }
        return nil
    }

    static func detectDrivers() -> DriverReport {
        let fm = FileManager.default
        let hasFuseT = [
            "/Library/Application Support/fuse-t",
            "/usr/local/lib/libfuse-t.dylib",
            "/opt/homebrew/lib/libfuse-t.dylib"
        ].contains { fm.fileExists(atPath: $0) }

        let hasMacFuse = fm.fileExists(atPath: "/Library/Filesystems/macfuse.fs")

        return DriverReport(
            hasFuseT: hasFuseT,
            hasMacFuse: hasMacFuse,
            ntfs3gPath: findExecutable("ntfs-3g"),
            fuseExt2Path: findExecutable("fuse-ext2"),
            ext4fusePath: findExecutable("ext4fuse"),
            brewPath: findExecutable("brew")
        )
    }

    static func runProcess(_ launchPath: String, _ arguments: [String]) -> (code: Int32, out: Data, err: String) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: launchPath)
        task.arguments = arguments

        let outPipe = Pipe()
        let errPipe = Pipe()
        task.standardOutput = outPipe
        task.standardError = errPipe

        do {
            try task.run()
            let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
            let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
            task.waitUntilExit()
            let errStr = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return (task.terminationStatus, outData, errStr)
        } catch {
            return (-1, Data(), error.localizedDescription)
        }
    }

    static func runAdminShell(_ shellCommand: String) -> (success: Bool, error: String) {
        let escaped = shellCommand
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let scriptSource = "do shell script \"\(escaped)\" with administrator privileges"
        guard let script = NSAppleScript(source: scriptSource) else {
            return (false, "无法创建系统授权脚本")
        }
        var errInfo: NSDictionary?
        script.executeAndReturnError(&errInfo)
        if let errInfo {
            let msg = (errInfo[NSAppleScript.errorMessage] as? String) ?? "管理员授权失败或已取消"
            return (false, msg)
        }
        return (true, "")
    }

    static func listExternalPartitions() throws -> [PartitionItem] {
        let res = runProcess("/usr/sbin/diskutil", ["list", "-plist", "external"])
        guard res.code == 0 else {
            throw NSError(domain: "DiskService", code: Int(res.code), userInfo: [
                NSLocalizedDescriptionKey: res.err.isEmpty ? "无法读取外置磁盘列表" : res.err
            ])
        }
        guard let root = try PropertyListSerialization.propertyList(from: res.out, format: nil) as? [String: Any],
              let disks = root["AllDisksAndPartitions"] as? [[String: Any]] else {
            return []
        }

        var candidates: [(parent: String, id: String)] = []
        var seen = Set<String>()

        for disk in disks {
            let parent = disk["DeviceIdentifier"] as? String ?? ""
            let parts = disk["Partitions"] as? [[String: Any]] ?? []
            let apfsVols = disk["APFSVolumes"] as? [[String: Any]] ?? []

            for p in parts {
                guard let pid = p["DeviceIdentifier"] as? String else { continue }
                let content = p["Content"] as? String ?? ""
                if ignoredContents.contains(content) { continue }
                if content == "Apple_APFS", !apfsVols.isEmpty { continue }
                if seen.insert(pid).inserted {
                    candidates.append((parent, pid))
                }
            }
            for v in apfsVols {
                if let vid = v["DeviceIdentifier"] as? String, seen.insert(vid).inserted {
                    candidates.append((parent, vid))
                }
            }
            if parts.isEmpty, apfsVols.isEmpty, !parent.isEmpty, seen.insert(parent).inserted {
                candidates.append((parent, parent))
            }
        }

        var items: [PartitionItem] = []
        for item in candidates {
            let infoRes = runProcess("/usr/sbin/diskutil", ["info", "-plist", item.id])
            guard infoRes.code == 0,
                  let info = try? PropertyListSerialization.propertyList(from: infoRes.out, format: nil) as? [String: Any] else {
                continue
            }
            if let built = buildPartition(parentDisk: item.parent, id: item.id, info: info) {
                items.append(built)
            }
        }
        return items
    }

    private static func buildPartition(parentDisk: String, id: String, info: [String: Any]) -> PartitionItem? {
        let content = (info["Content"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if ignoredContents.contains(content) { return nil }
        if ["GUID_partition_scheme", "FDisk_partition_scheme", "Apple_partition_scheme"].contains(content) {
            return nil
        }

        let fsType = (info["FilesystemType"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let fsName = (info["FilesystemName"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let fsDisplay = !fsName.isEmpty ? fsName : (!fsType.isEmpty ? fsType : (content.isEmpty ? "未知格式" : content))
        let mountPoint = (info["MountPoint"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let isMounted = !mountPoint.isEmpty
        let isWritable = isMounted ? (info["WritableVolume"] as? Bool ?? false) : false
        let volNameRaw = (info["VolumeName"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let volName = volNameRaw.isEmpty ? "未命名 (\(id))" : volNameRaw
        let deviceNode = info["DeviceNode"] as? String ?? "/dev/\(id)"
        let size = (info["TotalSize"] as? NSNumber)?.int64Value ?? (info["Size"] as? NSNumber)?.int64Value ?? 0
        let proto = (info["BusProtocol"] as? String ?? "外置存储").trimmingCharacters(in: .whitespacesAndNewlines)

        return PartitionItem(
            identifier: id,
            parentDisk: parentDisk.isEmpty ? id : parentDisk,
            deviceNode: deviceNode,
            volumeName: volName,
            fsType: fsType,
            fsDisplay: fsDisplay,
            content: content,
            sizeBytes: size,
            mountPoint: mountPoint,
            isMounted: isMounted,
            isWritable: isWritable,
            protocolName: proto
        )
    }

    static func sanitizeName(_ name: String, fallback: String) -> String {
        let invalid = CharacterSet(charactersIn: "/:\\*?\"<>|")
        let cleaned = name.components(separatedBy: invalid).joined(separator: "_").trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.isEmpty || cleaned == "." || cleaned == ".." {
            return fallback
        }
        return cleaned
    }

    static func chooseMountPoint(volumeName: String, identifier: String) -> String {
        let base = "/Volumes/" + sanitizeName(volumeName, fallback: "udisk_\(identifier)")
        let fm = FileManager.default
        if !fm.fileExists(atPath: base) { return base }
        var idx = 1
        while fm.fileExists(atPath: "\(base)_\(idx)") {
            idx += 1
        }
        return "\(base)_\(idx)"
    }

    static func shellQuote(_ s: String) -> String {
        "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    static func openInFinder(_ path: String) {
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }

    static func mountAndOpen(part: PartitionItem, drivers: DriverReport) -> (ok: Bool, message: String, needsDriverGuide: Bool) {
        switch part.fsCategory {
        case .nativeRW:
            if part.isMounted && part.isWritable {
                openInFinder(part.mountPoint)
                return (true, "已在 Finder 中打开「\(part.volumeName)」", false)
            }
            let res = runProcess("/usr/sbin/diskutil", ["mount", part.deviceNode])
            if res.code != 0 {
                return (false, res.err.isEmpty ? "挂载失败" : res.err, false)
            }
            if let refreshed = try? listExternalPartitions().first(where: { $0.identifier == part.identifier }),
               !refreshed.mountPoint.isEmpty {
                openInFinder(refreshed.mountPoint)
                return (true, "已挂载并打开「\(refreshed.volumeName)」", false)
            }
            return (false, "挂载成功但未找到挂载路径", false)

        case .ntfs:
            if part.isMounted && part.isWritable {
                openInFinder(part.mountPoint)
                return (true, "已在 Finder 中打开可读写 NTFS「\(part.volumeName)」", false)
            }
            guard drivers.canWriteNTFS, let ntfs3g = drivers.ntfs3gPath else {
                return (false, "缺少 NTFS 写入驱动（FUSE + ntfs-3g）", true)
            }
            let mp = chooseMountPoint(volumeName: part.volumeName, identifier: part.identifier)
            let label = sanitizeName(part.volumeName, fallback: "NTFS_Disk")
            var cmds: [String] = []
            if part.isMounted {
                cmds.append("/usr/sbin/diskutil unmount \(shellQuote(part.deviceNode)) || /sbin/umount \(shellQuote(part.mountPoint))")
            }
            cmds.append("mkdir -p \(shellQuote(mp))")
            cmds.append("\(shellQuote(ntfs3g)) \(shellQuote(part.deviceNode)) \(shellQuote(mp)) -o local,allow_other,auto_xattr,volname=\(shellQuote(label))")
            let authRes = runAdminShell(cmds.joined(separator: " && "))
            if authRes.success {
                openInFinder(mp)
                return (true, "已以可读写模式挂载并打开「\(part.volumeName)」", false)
            }
            _ = runAdminShell("rmdir \(shellQuote(mp)) 2>/dev/null || true")
            return (false, authRes.error, false)

        case .linuxExt:
            if part.isMounted {
                openInFinder(part.mountPoint)
                return (true, "已在 Finder 中打开「\(part.volumeName)」", false)
            }
            if drivers.canWriteExt, let fuseExt2 = drivers.fuseExt2Path {
                let mp = chooseMountPoint(volumeName: part.volumeName, identifier: part.identifier)
                let cmd = "mkdir -p \(shellQuote(mp)) && \(shellQuote(fuseExt2)) \(shellQuote(part.deviceNode)) \(shellQuote(mp)) -o rw+"
                let authRes = runAdminShell(cmd)
                if authRes.success {
                    openInFinder(mp)
                    return (true, "已以读写模式挂载 Linux 分区「\(part.volumeName)」", false)
                }
                return (false, authRes.error, false)
            }
            if drivers.canReadExt, let ext4fuse = drivers.ext4fusePath {
                let mp = chooseMountPoint(volumeName: part.volumeName, identifier: part.identifier)
                let cmd = "mkdir -p \(shellQuote(mp)) && \(shellQuote(ext4fuse)) \(shellQuote(part.deviceNode)) \(shellQuote(mp)) -o allow_other"
                let authRes = runAdminShell(cmd)
                if authRes.success {
                    openInFinder(mp)
                    return (true, "已以只读模式挂载「\(part.volumeName)」", false)
                }
                return (false, authRes.error, false)
            }
            return (false, "缺少 Linux ext2/3/4 驱动", true)

        case .unknown:
            let res = runProcess("/usr/sbin/diskutil", ["mount", part.deviceNode])
            if res.code == 0,
               let refreshed = try? listExternalPartitions().first(where: { $0.identifier == part.identifier }),
               !refreshed.mountPoint.isEmpty {
                openInFinder(refreshed.mountPoint)
                return (true, "已打开「\(refreshed.volumeName)」", false)
            }
            return (false, "暂不支持或无法挂载该格式（\(part.fsDisplay)）", false)
        }
    }

    static func ejectDisk(part: PartitionItem) -> (ok: Bool, message: String) {
        if part.isMounted {
            let unm = runProcess("/usr/sbin/diskutil", ["unmount", part.deviceNode])
            if unm.code != 0 {
                let auth = runAdminShell("/sbin/umount \(shellQuote(part.mountPoint))")
                if !auth.success {
                    return (false, "卸载失败：\(auth.error)")
                }
            }
        }
        let parentNode = "/dev/\(part.parentDisk)"
        let ej = runProcess("/usr/sbin/diskutil", ["eject", parentNode])
        if ej.code == 0 {
            return (true, "已安全弹出「\(part.volumeName)」，现在可以拔出 U 盘")
        }
        return (false, ej.err.isEmpty ? "弹出磁盘失败" : ej.err)
    }
}

// MARK: - 状态管理

@MainActor
final class AppViewModel: ObservableObject {
    static let shared = AppViewModel()

    @Published var partitions: [PartitionItem] = []
    @Published var drivers: DriverReport = DiskService.detectDrivers()
    @Published var isLoading = false
    @Published var busyID: String? = nil
    @Published var showDoctor = false
    @Published var toast: ToastMessage? = nil

    private var daSession: DASession?
    private var debounceTask: Task<Void, Never>?
    private var workspaceObservers: [NSObjectProtocol] = []

    private init() {
        startDiskMonitoring()
        refresh()
    }

    private func startDiskMonitoring() {
        if let session = DASessionCreate(kCFAllocatorDefault) {
            self.daSession = session
            let context = Unmanaged.passUnretained(self).toOpaque()
            let callback: @convention(c) (DADisk, UnsafeMutableRawPointer?) -> Void = { _, ctx in
                guard let ctx else { return }
                let vm = Unmanaged<AppViewModel>.fromOpaque(ctx).takeUnretainedValue()
                Task { @MainActor in
                    vm.scheduleDebouncedRefresh()
                }
            }
            DARegisterDiskAppearedCallback(session, nil, callback, context)
            DARegisterDiskDisappearedCallback(session, nil, callback, context)
            DASessionSetDispatchQueue(session, DispatchQueue.main)
        }

        let nc = NSWorkspace.shared.notificationCenter
        for name in [
            NSWorkspace.didMountNotification,
            NSWorkspace.didUnmountNotification,
            NSWorkspace.didRenameVolumeNotification
        ] {
            let obs = nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.scheduleDebouncedRefresh()
                }
            }
            workspaceObservers.append(obs)
        }
    }

    func scheduleDebouncedRefresh() {
        debounceTask?.cancel()
        debounceTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            if !Task.isCancelled {
                self.refresh()
            }
        }
    }

    func refresh() {
        isLoading = true
        Task.detached(priority: .userInitiated) {
            let drv = DiskService.detectDrivers()
            do {
                let list = try DiskService.listExternalPartitions()
                await MainActor.run {
                    self.drivers = drv
                    self.partitions = list
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.drivers = drv
                    self.isLoading = false
                    self.showToast(error.localizedDescription, isError: true)
                }
            }
        }
    }

    func openPartition(_ part: PartitionItem) {
        busyID = part.identifier
        let currentDrivers = drivers
        Task.detached(priority: .userInitiated) {
            let result = DiskService.mountAndOpen(part: part, drivers: currentDrivers)
            await MainActor.run {
                self.busyID = nil
                if result.needsDriverGuide {
                    self.showDoctor = true
                }
                self.showToast(result.message, isError: !result.ok)
                self.refresh()
            }
        }
    }

    func ejectPartition(_ part: PartitionItem) {
        busyID = part.identifier
        Task.detached(priority: .userInitiated) {
            let result = DiskService.ejectDisk(part: part)
            await MainActor.run {
                self.busyID = nil
                self.showToast(result.message, isError: !result.ok)
                self.refresh()
            }
        }
    }

    func showToast(_ text: String, isError: Bool = false) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            toast = ToastMessage(text: text, isError: isError)
        }
        Task {
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            await MainActor.run {
                if self.toast?.text == text {
                    withAnimation(.easeOut(duration: 0.25)) {
                        self.toast = nil
                    }
                }
            }
        }
    }
}

// MARK: - UI 组件

struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(color.opacity(0.12), in: Capsule())
    }
}

final class HoverState: ObservableObject {
    @Published var isHovered = false
}

struct DiskCardView: View {
    let part: PartitionItem
    let drivers: DriverReport
    let isBusy: Bool
    let onOpen: () -> Void
    let onEject: () -> Void

    @ObservedObject private var hover = HoverState()

    private var statusBadge: (String, Color) {
        if part.isMounted {
            return part.isWritable ? ("可读写", .green) : ("只读", .orange)
        }
        return ("未挂载", .secondary)
    }

    private var primaryTitle: String {
        if part.isMounted && part.isWritable {
            return "在 Finder 打开"
        }
        if part.fsCategory == .ntfs && !drivers.canWriteNTFS {
            return "安装驱动以写入"
        }
        if part.fsCategory == .linuxExt && !drivers.canReadExt {
            return "安装驱动"
        }
        return "读写打开"
    }

    var body: some View {
        HStack(spacing: 16) {
            // 左侧圆角图标块
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [part.accentColor.opacity(0.22), part.accentColor.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "externaldrive.fill")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(part.accentColor)
            }
            .frame(width: 54, height: 54)

            // 中间信息区
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(part.volumeName)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                    StatusBadge(text: statusBadge.0, color: statusBadge.1)
                }

                HStack(spacing: 6) {
                    Text(part.fsDisplay)
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6, style: .continuous))

                    Text("•")
                        .foregroundStyle(.tertiary)
                    Text(part.sizeHuman)
                    Text("•")
                        .foregroundStyle(.tertiary)
                    Text(part.identifier)
                        .font(.system(size: 12, design: .monospaced))
                }
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

                if part.isMounted {
                    Text(part.mountPoint)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 12)

            // 右侧操作按钮组
            HStack(spacing: 8) {
                Button(action: onOpen) {
                    HStack(spacing: 6) {
                        if isBusy {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: "folder.fill")
                                .font(.system(size: 12))
                        }
                        Text(primaryTitle)
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .disabled(isBusy)

                Button(action: onEject) {
                    Image(systemName: "eject.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 34, height: 32)
                        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .help("安全弹出 U 盘")
                .disabled(isBusy)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.background.opacity(hover.isHovered ? 0.95 : 0.82))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(hover.isHovered ? 0.14 : 0.07), lineWidth: 1)
        )
        .shadow(color: .black.opacity(hover.isHovered ? 0.08 : 0.04), radius: hover.isHovered ? 12 : 6, y: 3)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                hover.isHovered = hovering
            }
        }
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
                    Text("系统驱动与环境诊断")
                        .font(.system(size: 18, weight: .bold))
                    Text("FAT32 / ExFAT / APFS / HFS+ 原生可写；NTFS / ext4 需开源驱动支持")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("完成") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            VStack(spacing: 8) {
                DriverRow(name: "Homebrew 包管理器", ready: drivers.brewPath != nil, detail: drivers.brewPath ?? "未安装")
                DriverRow(name: "FUSE-T（推荐免内核扩展）", ready: drivers.hasFuseT, detail: drivers.hasFuseT ? "已就绪" : "未安装")
                DriverRow(name: "macFUSE（传统内核扩展）", ready: drivers.hasMacFuse, detail: drivers.hasMacFuse ? "已就绪" : "未安装")
                DriverRow(name: "ntfs-3g（NTFS 写入）", ready: drivers.ntfs3gPath != nil, detail: drivers.ntfs3gPath ?? "未安装")
                DriverRow(name: "fuse-ext2 / ext4fuse（Linux ext）", ready: drivers.fuseExt2Path != nil || drivers.ext4fusePath != nil, detail: drivers.fuseExt2Path ?? drivers.ext4fusePath ?? "未安装")
            }
            .padding(14)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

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
                        Button("复制命令") {
                            onCopy(installCmd)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                    .padding(10)
                    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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
                .foregroundStyle(ready ? .green : .secondary)
            Text(name)
                .font(.system(size: 13, weight: .medium))
            Spacer()
            Text(detail)
                .font(.system(size: 11.5, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}

struct ContentView: View {
    @ObservedObject var vm = AppViewModel.shared

    var body: some View {
        ZStack(alignment: .bottom) {
            VisualEffectBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // 顶部栏
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.blue, Color.cyan],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Image(systemName: "externaldrive.fill.badge.checkmark")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 40, height: 40)
                    .shadow(color: .blue.opacity(0.25), radius: 6, y: 2)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("I disk")
                            .font(.system(size: 18, weight: .bold))
                        Text("macOS 多格式 U 盘一键读写助手")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        vm.showDoctor = true
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(vm.drivers.canWriteNTFS ? Color.green : Color.orange)
                                .frame(width: 7, height: 7)
                            Text("驱动诊断")
                                .font(.system(size: 12.5, weight: .medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.primary.opacity(0.06), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        vm.refresh()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 12, weight: .semibold))
                            Text("刷新")
                                .font(.system(size: 12.5, weight: .medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.primary.opacity(0.06), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(vm.isLoading)
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 16)

                Divider().opacity(0.5)

                // 主体内容区
                if vm.partitions.isEmpty {
                    VStack(spacing: 14) {
                        Spacer()
                        ZStack {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(Color.primary.opacity(0.04))
                                .frame(width: 84, height: 84)
                            Image(systemName: "externaldrive.badge.plus")
                                .font(.system(size: 34))
                                .foregroundStyle(.secondary)
                        }
                        Text("未检测到外置 U 盘或移动硬盘")
                            .font(.system(size: 16, weight: .semibold))
                        Text("插入后点击右上角「刷新」，支持 FAT32 / ExFAT / APFS / HFS+ / NTFS / ext4")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.secondary)
                        Button("立即扫描") {
                            vm.refresh()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .padding(.top, 4)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(vm.partitions) { part in
                                DiskCardView(
                                    part: part,
                                    drivers: vm.drivers,
                                    isBusy: vm.busyID == part.identifier,
                                    onOpen: { vm.openPartition(part) },
                                    onEject: { vm.ejectPartition(part) }
                                )
                            }
                        }
                        .padding(24)
                    }
                }
            }

            // 悬浮圆角 Toast
            if let toast = vm.toast {
                HStack(spacing: 8) {
                    Image(systemName: toast.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .foregroundStyle(toast.isError ? .red : .green)
                    Text(toast.text)
                        .font(.system(size: 12.5, weight: .medium))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.1), lineWidth: 1))
                .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                .padding(.bottom, 18)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(minWidth: 680, minHeight: 480)
        .sheet(isPresented: $vm.showDoctor) {
            DoctorSheetView(drivers: vm.drivers) { cmd in
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(cmd, forType: .string)
                vm.showToast("已复制安装命令到剪贴板")
            }
        }
    }
}

struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .windowBackground
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

struct MenuBarContentView: View {
    @ObservedObject var vm = AppViewModel.shared
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            // 顶部栏
            HStack(spacing: 10) {
                Image(systemName: "externaldrive.fill.badge.checkmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                Text("I disk")
                    .font(.system(size: 14, weight: .bold))
                Text("\(vm.partitions.count)")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.primary.opacity(0.08), in: Capsule())
                Spacer()
                Button {
                    vm.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.plain)
                .disabled(vm.isLoading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            Divider().opacity(0.5)

            if vm.partitions.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "externaldrive.badge.plus")
                        .font(.system(size: 24))
                        .foregroundStyle(.secondary)
                    Text("暂未插入外置 U 盘")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(vm.partitions) { part in
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(part.accentColor.opacity(0.16))
                                    .frame(width: 32, height: 32)
                                    .overlay(
                                        Image(systemName: "externaldrive.fill")
                                            .font(.system(size: 14))
                                            .foregroundStyle(part.accentColor)
                                    )

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 5) {
                                        Text(part.volumeName)
                                            .font(.system(size: 12.5, weight: .semibold))
                                            .lineLimit(1)
                                        Circle()
                                            .fill(part.isMounted ? (part.isWritable ? Color.green : Color.orange) : Color.secondary)
                                            .frame(width: 6, height: 6)
                                    }
                                    Text("\(part.fsDisplay) • \(part.sizeHuman)")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 4)

                                Button {
                                    vm.openPartition(part)
                                } label: {
                                    Text("打开")
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)
                                .disabled(vm.busyID == part.identifier)

                                Button {
                                    vm.ejectPartition(part)
                                } label: {
                                    Image(systemName: "eject.fill")
                                        .font(.system(size: 11))
                                        .frame(width: 26, height: 24)
                                        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .disabled(vm.busyID == part.identifier)
                            }
                            .padding(10)
                            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        }
                    }
                    .padding(12)
                }
                .frame(maxHeight: 260)
            }

            Divider().opacity(0.5)

            // 底部快捷栏
            HStack {
                Button("打开主窗口") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .medium))

                Spacer()

                Button("驱动诊断") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                    vm.showDoctor = true
                }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)

                Text("•")
                    .foregroundStyle(.tertiary)

                Button("退出") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .frame(width: 340)
    }
}

@main
struct IDiskApp: App {
    var body: some Scene {
        Window("I disk", id: "main") {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 720, height: 520)

        MenuBarExtra("I disk", systemImage: "externaldrive.fill.badge.checkmark") {
            MenuBarContentView()
        }
        .menuBarExtraStyle(.window)
    }
}
