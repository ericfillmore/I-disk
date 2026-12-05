import AppKit
import DiskArbitration
import Foundation
import SwiftUI

// MARK: - 统一高级色调（克制工业风）

enum Theme {
    static let brandAccent = Color(red: 0.23, green: 0.51, blue: 0.96) // 精密冷蓝
    static let iconGradTop = Color(red: 0.14, green: 0.17, blue: 0.22) // 钛空深灰
    static let iconGradBottom = Color(red: 0.20, green: 0.24, blue: 0.31)
    static let cardIconBg = Color.primary.opacity(0.06)
    static let statusReady = Color(red: 0.18, green: 0.72, blue: 0.45)
    static let statusReadOnly = Color(red: 0.88, green: 0.58, blue: 0.16)
}

// MARK: - 数据模型

enum FSCategory: String {
    case nativeRW
    case ntfs
    case linuxExt
    case unknown
}

enum FormatTarget: String, CaseIterable, Identifiable {
    case exfat = "ExFAT"
    case fat32 = "MS-DOS FAT32"
    case apfs = "APFS"
    case hfsPlus = "JHFS+"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .exfat: return "ExFAT（Mac / Windows 通用，推荐）"
        case .fat32: return "MS-DOS FAT32（兼容老设备，单文件 ≤ 4GB）"
        case .apfs: return "APFS（仅限 macOS，高速现代格式）"
        case .hfsPlus: return "Mac OS 扩展日志式 (HFS+)"
        }
    }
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
    let usedBytes: Int64?
    let freeBytes: Int64?
    let mountPoint: String
    let isMounted: Bool
    let isWritable: Bool
    let isExternal: Bool
    let protocolName: String

    var sizeHuman: String {
        ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file)
    }

    var usedRatio: Double? {
        guard let used = usedBytes, sizeBytes > 0 else { return nil }
        return min(max(Double(used) / Double(sizeBytes), 0), 1)
    }

    var spaceSummary: String? {
        guard let used = usedBytes, let free = freeBytes else { return nil }
        let usedStr = ByteCountFormatter.string(fromByteCount: used, countStyle: .file)
        let freeStr = ByteCountFormatter.string(fromByteCount: free, countStyle: .file)
        return "已用 \(usedStr) · 可用 \(freeStr)"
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

    // 系统内置盘中无需展示的隐藏辅助卷名
    private static let ignoredSystemVolumeNames: Set<String> = [
        "Preboot", "Recovery", "VM", "Update", "xART", "iSCPreboot", "Hardware"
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

    static func listAllPartitions() throws -> [PartitionItem] {
        let external = try fetchPartitions(scopeArg: "external", isExternal: true)
        let internalDisks = (try? fetchPartitions(scopeArg: "internal", isExternal: false)) ?? []
        return external + internalDisks
    }

    private static func fetchPartitions(scopeArg: String, isExternal: Bool) throws -> [PartitionItem] {
        let res = runProcess("/usr/sbin/diskutil", ["list", "-plist", scopeArg])
        guard res.code == 0 else {
            throw NSError(domain: "DiskService", code: Int(res.code), userInfo: [
                NSLocalizedDescriptionKey: res.err.isEmpty ? "无法读取磁盘列表" : res.err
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
            if let built = buildPartition(parentDisk: item.parent, id: item.id, info: info, isExternal: isExternal) {
                items.append(built)
            }
        }
        return items
    }

    private static func buildPartition(parentDisk: String, id: String, info: [String: Any], isExternal: Bool) -> PartitionItem? {
        let content = (info["Content"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if ignoredContents.contains(content) { return nil }
        if ["GUID_partition_scheme", "FDisk_partition_scheme", "Apple_partition_scheme"].contains(content) {
            return nil
        }

        let volNameRaw = (info["VolumeName"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !isExternal {
            // 系统盘过滤掉未挂载的隐藏辅助卷或恢复卷
            if ignoredSystemVolumeNames.contains(volNameRaw) { return nil }
            let mpCheck = (info["MountPoint"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if mpCheck.hasPrefix("/System/Volumes/") && mpCheck != "/System/Volumes/Data" {
                return nil
            }
            if volNameRaw.isEmpty && mpCheck.isEmpty { return nil }
        }

        let fsType = (info["FilesystemType"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let fsName = (info["FilesystemName"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let fsDisplay = !fsName.isEmpty ? fsName : (!fsType.isEmpty ? fsType : (content.isEmpty ? "未知格式" : content))
        let mountPoint = (info["MountPoint"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let isMounted = !mountPoint.isEmpty
        let isWritable = isMounted ? (info["WritableVolume"] as? Bool ?? false) : false
        let volName = volNameRaw.isEmpty ? "未命名 (\(id))" : volNameRaw
        let deviceNode = info["DeviceNode"] as? String ?? "/dev/\(id)"
        let totalSize = (info["TotalSize"] as? NSNumber)?.int64Value ?? (info["Size"] as? NSNumber)?.int64Value ?? 0
        let proto = (info["BusProtocol"] as? String ?? (isExternal ? "外置存储" : "内置硬盘")).trimmingCharacters(in: .whitespacesAndNewlines)

        // 计算已用与可用容量
        var usedBytes: Int64? = nil
        var freeBytes: Int64? = nil
        var effectiveTotal = totalSize

        if isMounted {
            if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: mountPoint) {
                let fsSize = (attrs[.systemSize] as? NSNumber)?.int64Value ?? totalSize
                let fsFree = (attrs[.systemFreeSize] as? NSNumber)?.int64Value
                if fsSize > 0 { effectiveTotal = fsSize }
                if let fsFree {
                    freeBytes = fsFree
                    usedBytes = max(effectiveTotal - fsFree, 0)
                }
            }
        } else if let freeSpace = (info["FreeSpace"] as? NSNumber)?.int64Value, effectiveTotal > 0 {
            freeBytes = freeSpace
            usedBytes = max(effectiveTotal - freeSpace, 0)
        }

        return PartitionItem(
            identifier: id,
            parentDisk: parentDisk.isEmpty ? id : parentDisk,
            deviceNode: deviceNode,
            volumeName: volName,
            fsType: fsType,
            fsDisplay: fsDisplay,
            content: content,
            sizeBytes: effectiveTotal,
            usedBytes: usedBytes,
            freeBytes: freeBytes,
            mountPoint: mountPoint,
            isMounted: isMounted,
            isWritable: isWritable,
            isExternal: isExternal,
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
            if part.isMounted && (part.isWritable || !part.isExternal) {
                openInFinder(part.mountPoint)
                return (true, "已在 Finder 中打开「\(part.volumeName)」", false)
            }
            let res = runProcess("/usr/sbin/diskutil", ["mount", part.deviceNode])
            if res.code != 0 {
                return (false, res.err.isEmpty ? "挂载失败" : res.err, false)
            }
            if let refreshed = try? listAllPartitions().first(where: { $0.identifier == part.identifier }),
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
                return (false, "缺少 NTFS 写入驱动（macFUSE + ntfs-3g）", true)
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
               let refreshed = try? listAllPartitions().first(where: { $0.identifier == part.identifier }),
               !refreshed.mountPoint.isEmpty {
                openInFinder(refreshed.mountPoint)
                return (true, "已打开「\(refreshed.volumeName)」", false)
            }
            return (false, "暂不支持或无法挂载该格式（\(part.fsDisplay)）", false)
        }
    }

    static func ejectDisk(part: PartitionItem) -> (ok: Bool, message: String) {
        guard part.isExternal else {
            return (false, "系统内置磁盘不允许弹出")
        }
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

    static func renameVolume(part: PartitionItem, newName: String) -> (ok: Bool, message: String) {
        guard part.isExternal else {
            return (false, "为保障系统安全，禁止修改系统盘名称")
        }
        let cleaned = sanitizeName(newName, fallback: "")
        guard !cleaned.isEmpty else {
            return (false, "卷名不能为空或包含非法字符")
        }
        let res = runProcess("/usr/sbin/diskutil", ["rename", part.deviceNode, cleaned])
        if res.code == 0 {
            return (true, "已将卷名修改为「\(cleaned)」")
        }
        return (false, res.err.isEmpty ? "修改卷名失败（NTFS 格式需先格式化为 ExFAT/APFS 才可改名）" : res.err)
    }

    static func formatVolume(part: PartitionItem, format: FormatTarget, newName: String) -> (ok: Bool, message: String) {
        guard part.isExternal else {
            return (false, "安全拦截：严禁格式化系统内置磁盘")
        }
        let cleaned = sanitizeName(newName, fallback: "I-DISK")
        let finalName = format == .fat32 ? String(cleaned.prefix(11)).uppercased() : cleaned

        // 若当前是 FUSE 挂载的 NTFS，先尝试卸载
        if part.isMounted {
            let unm = runProcess("/usr/sbin/diskutil", ["unmount", part.deviceNode])
            if unm.code != 0 {
                _ = runAdminShell("/sbin/umount \(shellQuote(part.mountPoint))")
            }
        }

        let res = runProcess("/usr/sbin/diskutil", ["eraseVolume", format.rawValue, finalName, part.deviceNode])
        if res.code == 0 {
            return (true, "已成功格式化为 \(format.rawValue)（卷名：\(finalName)）")
        }
        return (false, res.err.isEmpty ? "格式化失败，请确认设备未被其他程序占用" : res.err)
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
    @Published var formatTargetPart: PartitionItem? = nil
    @Published var renameTargetPart: PartitionItem? = nil
    @Published var toast: ToastMessage? = nil

    private var daSession: DASession?
    private var debounceTask: Task<Void, Never>?
    private var workspaceObservers: [NSObjectProtocol] = []

    var externalPartitions: [PartitionItem] {
        partitions.filter { $0.isExternal }
    }

    var internalPartitions: [PartitionItem] {
        partitions.filter { !$0.isExternal }
    }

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
                let list = try DiskService.listAllPartitions()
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

    func renamePartition(_ part: PartitionItem, to newName: String) {
        busyID = part.identifier
        Task.detached(priority: .userInitiated) {
            let result = DiskService.renameVolume(part: part, newName: newName)
            await MainActor.run {
                self.busyID = nil
                self.renameTargetPart = nil
                self.showToast(result.message, isError: !result.ok)
                self.refresh()
            }
        }
    }

    func formatPartition(_ part: PartitionItem, format: FormatTarget, newName: String) {
        busyID = part.identifier
        Task.detached(priority: .userInitiated) {
            let result = DiskService.formatVolume(part: part, format: format, newName: newName)
            await MainActor.run {
                self.busyID = nil
                self.formatTargetPart = nil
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
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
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
    let onRename: () -> Void
    let onFormat: () -> Void
    let onCopyPath: () -> Void

    @ObservedObject private var hover = HoverState()

    private var statusBadge: (String, Color) {
        if part.isMounted {
            if !part.isExternal {
                return ("系统卷", .secondary)
            }
            return part.isWritable ? ("可读写", Theme.statusReady) : ("只读", Theme.statusReadOnly)
        }
        return ("未挂载", .secondary)
    }

    private var primaryTitle: String {
        if part.isMounted && (part.isWritable || !part.isExternal) {
            return "打开"
        }
        if part.fsCategory == .ntfs && !drivers.canWriteNTFS {
            return "安装驱动"
        }
        if part.fsCategory == .linuxExt && !drivers.canReadExt {
            return "安装驱动"
        }
        return "读写打开"
    }

    private var barColor: Color {
        guard let ratio = part.usedRatio else { return Theme.brandAccent }
        if ratio > 0.9 { return .red }
        if ratio > 0.78 { return Theme.statusReadOnly }
        return Theme.brandAccent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                // 统一冷峻工业风圆角图标块
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.cardIconBg)
                    Image(systemName: part.isExternal ? "externaldrive.fill" : "internaldrive.fill")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(part.isExternal ? Theme.brandAccent : .secondary)
                }
                .frame(width: 48, height: 48)

                // 中间信息区
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(part.volumeName)
                            .font(.system(size: 15, weight: .semibold))
                            .lineLimit(1)
                        StatusBadge(text: statusBadge.0, color: statusBadge.1)
                    }

                    HStack(spacing: 6) {
                        Text(part.fsDisplay)
                            .font(.system(size: 11.5, weight: .medium))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text(part.sizeHuman)
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text(part.protocolName)
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text(part.identifier)
                            .font(.system(size: 11.5, design: .monospaced))
                    }
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }

                Spacer(minLength: 10)

                // 右侧操作按钮组
                HStack(spacing: 6) {
                    Button(action: onOpen) {
                        HStack(spacing: 5) {
                            if isBusy {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "folder.fill")
                                    .font(.system(size: 11.5))
                            }
                            Text(primaryTitle)
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 7.5)
                        .background(
                            part.isExternal ? Theme.brandAccent : Color.primary.opacity(0.09),
                            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                        )
                        .foregroundStyle(part.isExternal ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                    .disabled(isBusy)

                    if part.isExternal {
                        Button(action: onEject) {
                            Image(systemName: "eject.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                                .frame(width: 32, height: 30)
                                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                        .buttonStyle(.plain)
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
                                .font(.system(size: 12, weight: .semibold))
                                .frame(width: 30, height: 30)
                                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                        .menuStyle(.borderlessButton)
                        .menuIndicator(.hidden)
                        .frame(width: 30, height: 30)
                        .disabled(isBusy)
                    }
                }
            }

            // 容量使用率圆角进度条 + 路径信息
            if let ratio = part.usedRatio, let space = part.spaceSummary {
                VStack(alignment: .leading, spacing: 5) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(Color.primary.opacity(0.07))
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(barColor.opacity(0.85))
                                .frame(width: max(geo.size.width * ratio, 4))
                        }
                    }
                    .frame(height: 5)

                    HStack {
                        Text(space)
                        Spacer()
                        if part.isMounted {
                            Text(part.mountPoint)
                                .font(.system(size: 10.5, design: .monospaced))
                                .lineLimit(1)
                        }
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                }
            } else if part.isMounted {
                Text(part.mountPoint)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .padding(15)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(.background.opacity(hover.isHovered ? 0.96 : 0.84))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(Color.primary.opacity(hover.isHovered ? 0.14 : 0.07), lineWidth: 1)
        )
        .shadow(color: .black.opacity(hover.isHovered ? 0.07 : 0.03), radius: hover.isHovered ? 10 : 5, y: 2)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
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
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("\(count)")
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Color.primary.opacity(0.07), in: Capsule())
                .foregroundStyle(.secondary)
            Spacer()
            Text(subtitle)
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 2)
    }
}

// MARK: - 格式化与改名弹窗

final class FormatFormState: ObservableObject {
    @Published var volumeName: String
    @Published var selectedFormat: FormatTarget = .exfat

    init(initialName: String) {
        self.volumeName = initialName
    }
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
                    .overlay(
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    )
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
                .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text("新卷名称")
                    .font(.system(size: 12.5, weight: .semibold))
                TextField("例如：I-DISK", text: $form.volumeName)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("目标文件系统格式")
                    .font(.system(size: 12.5, weight: .semibold))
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
            .padding(.top, 4)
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
            Text("修改卷名")
                .font(.system(size: 16, weight: .bold))
            Text("设备：\(part.deviceNode)（\(part.fsDisplay)）")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            TextField("输入新名称", text: $form.name)
                .textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("保存") {
                    onConfirm(form.name)
                }
                .buttonStyle(.borderedProminent)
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
                DriverRow(name: "macFUSE（NTFS 驱动依赖）", ready: drivers.hasMacFuse, detail: drivers.hasMacFuse ? "已就绪" : "未安装")
                DriverRow(name: "FUSE-T（可选用户态后端）", ready: drivers.hasFuseT, detail: drivers.hasFuseT ? "已就绪" : "未安装")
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
                .foregroundStyle(ready ? Theme.statusReady : .secondary)
            Text(name)
                .font(.system(size: 13, weight: .medium))
            Spacer()
            Text(detail)
                .font(.system(size: 11.5, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - 主窗口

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
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Theme.iconGradTop, Theme.iconGradBottom],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                            )
                        Image(systemName: "externaldrive.fill.badge.checkmark")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 40, height: 40)
                    .shadow(color: .black.opacity(0.18), radius: 5, y: 2)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("I disk")
                            .font(.system(size: 18, weight: .bold))
                        Text("macOS 磁盘与多格式 U 盘管理")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        vm.showDoctor = true
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(vm.drivers.canWriteNTFS ? Theme.statusReady : Theme.statusReadOnly)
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

                // 分区列表（外置 + 系统内置分开展示）
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // 第一分区：外置存储设备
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
                                        .foregroundStyle(.secondary)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("暂未插入外置 U 盘或移动硬盘")
                                            .font(.system(size: 13.5, weight: .semibold))
                                        Text("插入后将自动识别，支持 FAT32 / ExFAT / APFS / HFS+ / NTFS / ext4")
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                }
                                .padding(18)
                                .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
                                )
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

                        // 第二分区：系统内置硬盘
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
                    .padding(24)
                }
            }

            // 悬浮圆角 Toast
            if let toast = vm.toast {
                HStack(spacing: 8) {
                    Image(systemName: toast.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .foregroundStyle(toast.isError ? .red : Theme.statusReady)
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
        .frame(minWidth: 700, minHeight: 520)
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

// MARK: - 顶部菜单栏面板（分区分组显示所有硬盘）

struct MenuBarContentView: View {
    @ObservedObject var vm = AppViewModel.shared
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            // 顶部栏
            HStack(spacing: 10) {
                Image(systemName: "externaldrive.fill.badge.checkmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.brandAccent)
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

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // 外置存储区
                    VStack(alignment: .leading, spacing: 6) {
                        Text("外置存储 (\(vm.externalPartitions.count))")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 4)

                        if vm.externalPartitions.isEmpty {
                            Text("暂未插入外置 U 盘")
                                .font(.system(size: 12))
                                .foregroundStyle(.tertiary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        } else {
                            ForEach(vm.externalPartitions) { part in
                                MenuBarDiskRow(part: part, vm: vm)
                            }
                        }
                    }

                    // 系统内置磁盘区
                    if !vm.internalPartitions.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("系统内置 (\(vm.internalPartitions.count))")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)

                            ForEach(vm.internalPartitions) { part in
                                MenuBarDiskRow(part: part, vm: vm)
                            }
                        }
                    }
                }
                .padding(12)
            }
            .frame(maxHeight: 340)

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

                Text("·")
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
        .frame(width: 360)
    }
}

struct MenuBarDiskRow: View {
    let part: PartitionItem
    @ObservedObject var vm: AppViewModel

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.06))
                .frame(width: 32, height: 32)
                .overlay(
                    Image(systemName: part.isExternal ? "externaldrive.fill" : "internaldrive.fill")
                        .font(.system(size: 13.5))
                        .foregroundStyle(part.isExternal ? Theme.brandAccent : .secondary)
                )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(part.volumeName)
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                    Circle()
                        .fill(part.isMounted ? (part.isExternal ? (part.isWritable ? Theme.statusReady : Theme.statusReadOnly) : Color.secondary) : Color.secondary.opacity(0.5))
                        .frame(width: 6, height: 6)
                }
                Text("\(part.fsDisplay) · \(part.sizeHuman)")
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
                    .background(
                        part.isExternal ? Theme.brandAccent : Color.primary.opacity(0.09),
                        in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                    )
                    .foregroundStyle(part.isExternal ? Color.white : Color.primary)
            }
            .buttonStyle(.plain)
            .disabled(vm.busyID == part.identifier)

            if part.isExternal {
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
        }
        .padding(9)
        .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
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
