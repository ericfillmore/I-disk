import AppKit
import DiskArbitration
import Foundation
import SwiftUI

// MARK: - 方案 A：胡桃木书房 & 羊皮纸暖色拟物色调

enum Theme {
    static let brandAccent = Color(red: 0.78, green: 0.42, blue: 0.14)    // 暖焦糖琥珀
    static let navTop = Color(red: 0.48, green: 0.30, blue: 0.17)         // 胡桃木顶部高光
    static let navMid = Color(red: 0.34, green: 0.20, blue: 0.11)
    static let navBot = Color(red: 0.26, green: 0.15, blue: 0.08)         // 胡桃木底部深棕
    static let shelfTop = Color(red: 0.54, green: 0.35, blue: 0.20)       // 实木置物板面
    static let shelfEdge = Color(red: 0.36, green: 0.22, blue: 0.12)      // 实木置物板厚度边
    static let statusReady = Color(red: 0.20, green: 0.56, blue: 0.28)    // 复古森林绿
    static let statusReadOnly = Color(red: 0.84, green: 0.48, blue: 0.10) // 暖琥珀橙
    static let paperBase = Color(red: 0.96, green: 0.93, blue: 0.88)      // 羊皮纸米白底
    static let paperLine = Color(red: 0.92, green: 0.88, blue: 0.81)
    static let cardBorder = Color(red: 0.78, green: 0.71, blue: 0.61)
    static let textPrimary = Color(red: 0.19, green: 0.14, blue: 0.09)
    static let textSecondary = Color(red: 0.46, green: 0.39, blue: 0.31)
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
    let fuseTLibPath: String?
    let hasMacFuse: Bool
    let isMacFuseLoaded: Bool
    let ntfs3gPath: String?
    let ntfs3gFuseTPath: String?
    let ntfsfixPath: String?
    let fuseExt2Path: String?
    let ext4fusePath: String?
    let brewPath: String?

    var hasAnyFuse: Bool { hasFuseT || isMacFuseLoaded || hasMacFuse }
    var usingFuseTForNTFS: Bool { hasFuseT && ntfs3gFuseTPath != nil && !isMacFuseLoaded }
    var effectiveNTFS3GPath: String? {
        if hasFuseT && !isMacFuseLoaded, let ft = ntfs3gFuseTPath {
            return ft
        }
        if isMacFuseLoaded, let mf = ntfs3gPath {
            return mf
        }
        return ntfs3gFuseTPath ?? ntfs3gPath
    }
    var canWriteNTFS: Bool {
        (hasFuseT && ntfs3gFuseTPath != nil) || (isMacFuseLoaded && ntfs3gPath != nil) || (hasAnyFuse && effectiveNTFS3GPath != nil)
    }
    var canWriteExt: Bool { hasAnyFuse && fuseExt2Path != nil }
    var canReadExt: Bool { hasAnyFuse && (fuseExt2Path != nil || ext4fusePath != nil) }
}

struct NTFSTroubleInfo: Identifiable {
    let id = UUID()
    let part: PartitionItem
    let rawError: String
    var isPermissionDenied: Bool { rawError.localizedCaseInsensitiveContains("Operation not permitted") }
    var isUnsafeState: Bool {
        rawError.localizedCaseInsensitiveContains("unsafe state")
            || rawError.localizedCaseInsensitiveContains("hibernated")
    }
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

    static func ensureFuseTNTFS3G(sourcePath: String?, fuseTLibPath: String?) -> String? {
        let fm = FileManager.default
        // 1. 优先使用 App 内置的 FUSE-T 版 ntfs-3g
        if let resDir = Bundle.main.resourcePath {
            let bundled = (resDir as NSString).appendingPathComponent("ntfs-3g-fuset")
            if fm.isExecutableFile(atPath: bundled) {
                return bundled
            }
        }
        // 2. 检查用户缓存目录
        let cacheDir = (NSHomeDirectory() as NSString).appendingPathComponent("Library/Caches/I-disk")
        let cachedBin = (cacheDir as NSString).appendingPathComponent("ntfs-3g-fuset")
        if fm.isExecutableFile(atPath: cachedBin) {
            return cachedBin
        }
        // 3. 动态从已安装的 ntfs-3g 生成 FUSE-T 链接版（免内核扩展、免降级安全性）
        guard let src = sourcePath, let fuseTLib = fuseTLibPath else { return nil }
        do {
            try fm.createDirectory(atPath: cacheDir, withIntermediateDirectories: true)
            if fm.fileExists(atPath: cachedBin) {
                try fm.removeItem(atPath: cachedBin)
            }
            try fm.copyItem(atPath: src, toPath: cachedBin)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: cachedBin)
        } catch {
            return nil
        }

        let relink = runProcess("/usr/bin/install_name_tool", [
            "-change", "/usr/local/lib/libfuse.2.dylib", fuseTLib, cachedBin
        ])
        if relink.code != 0 {
            try? fm.removeItem(atPath: cachedBin)
            return nil
        }
        let sign = runProcess("/usr/bin/codesign", ["--force", "--sign", "-", cachedBin])
        if sign.code != 0 {
            try? fm.removeItem(atPath: cachedBin)
            return nil
        }
        return cachedBin
    }

    static func detectDrivers() -> DriverReport {
        let fm = FileManager.default
        let fuseTLibPath = [
            "/usr/local/lib/libfuse-t.dylib",
            "/Library/Application Support/fuse-t/lib/libfuse-t.dylib",
            "/opt/homebrew/lib/libfuse-t.dylib"
        ].first { fm.fileExists(atPath: $0) }

        let hasFuseT = fuseTLibPath != nil || fm.fileExists(atPath: "/Library/Application Support/fuse-t")
        let hasMacFuse = fm.fileExists(atPath: "/Library/Filesystems/macfuse.fs")
        let isMacFuseLoaded: Bool = {
            guard hasMacFuse else { return false }
            let kextRes = runProcess("/usr/sbin/kextstat", ["-b", "io.macfuse.filesystems.macfuse"])
            if let out = String(data: kextRes.out, encoding: .utf8),
               out.localizedCaseInsensitiveContains("macfuse") {
                return true
            }
            return fm.fileExists(atPath: "/dev/macfuse0")
        }()

        let ntfs3gPath = findExecutable("ntfs-3g")
        let ntfs3gFuseTPath = hasFuseT ? ensureFuseTNTFS3G(sourcePath: ntfs3gPath, fuseTLibPath: fuseTLibPath) : nil

        return DriverReport(
            hasFuseT: hasFuseT,
            fuseTLibPath: fuseTLibPath,
            hasMacFuse: hasMacFuse,
            isMacFuseLoaded: isMacFuseLoaded,
            ntfs3gPath: ntfs3gPath,
            ntfs3gFuseTPath: ntfs3gFuseTPath,
            ntfsfixPath: findExecutable("ntfsfix"),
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
            guard drivers.canWriteNTFS, let ntfs3g = drivers.effectiveNTFS3GPath else {
                return (false, "缺少 NTFS 写入驱动（FUSE-T / macFUSE + ntfs-3g）", true)
            }
            let mp = chooseMountPoint(volumeName: part.volumeName, identifier: part.identifier)
            let label = sanitizeName(part.volumeName, fallback: "NTFS_Disk")
            let opts = drivers.usingFuseTForNTFS
                ? "local,allow_other,auto_xattr,big_writes,volname=\(label)"
                : "local,allow_other,auto_xattr,volname=\(label)"
            var cmds: [String] = []
            if part.isMounted {
                cmds.append("(/usr/sbin/diskutil unmount \(shellQuote(part.deviceNode)) || /sbin/umount \(shellQuote(part.mountPoint)) || true)")
            }
            cmds.append("mkdir -p \(shellQuote(mp))")
            cmds.append("\(shellQuote(ntfs3g)) \(shellQuote(part.deviceNode)) \(shellQuote(mp)) -o \(shellQuote(opts))")
            let authRes = runAdminShell(cmds.joined(separator: " && "))
            if authRes.success {
                openInFinder(mp)
                let engineTag = drivers.usingFuseTForNTFS ? "FUSE-T 免内核扩展" : "macFUSE"
                return (true, "已通过 \(engineTag) 以可读写模式打开「\(part.volumeName)」", false)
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

    static func findOccupyingProcesses(mountPoint: String) -> [String] {
        guard !mountPoint.isEmpty else { return [] }
        let res = runProcess("/usr/sbin/lsof", ["-F", "c", "+D", mountPoint])
        guard res.code == 0 || !res.out.isEmpty,
              let text = String(data: res.out, encoding: .utf8) else {
            return []
        }
        var names: [String] = []
        var seen = Set<String>()
        for line in text.split(separator: "\n") where line.hasPrefix("c") {
            let name = String(line.dropFirst()).trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty && name != "lsof" && seen.insert(name).inserted {
                names.append(name)
            }
            if names.count >= 4 { break }
        }
        return names
    }

    static func openReadOnly(part: PartitionItem) -> (ok: Bool, message: String) {
        if part.isMounted {
            openInFinder(part.mountPoint)
            return (true, "已在 Finder 中以只读模式打开「\(part.volumeName)」")
        }
        let res = runProcess("/usr/sbin/diskutil", ["mount", "readOnly", part.deviceNode])
        if res.code == 0,
           let refreshed = try? listAllPartitions().first(where: { $0.identifier == part.identifier }),
           !refreshed.mountPoint.isEmpty {
            openInFinder(refreshed.mountPoint)
            return (true, "已以只读模式挂载并打开「\(refreshed.volumeName)」")
        }
        return (false, res.err.isEmpty ? "只读挂载失败" : res.err)
    }

    @discardableResult
    static func openTerminalAndRun(_ command: String) -> (ok: Bool, error: String) {
        let escaped = command
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let scriptSource = """
        tell application "Terminal"
            activate
            do script "\(escaped)"
        end tell
        """
        guard let script = NSAppleScript(source: scriptSource) else {
            return (false, "无法创建 Terminal 脚本")
        }
        var err: NSDictionary?
        script.executeAndReturnError(&err)
        if let err {
            let msg = (err[NSAppleScript.errorMessage] as? String) ?? "无法唤起终端（请在系统设置→隐私与安全性→自动化中允许 I disk 控制终端）"
            return (false, msg)
        }
        return (true, "")
    }

    static func buildNTFSRepairAndMountCommand(part: PartitionItem, drivers: DriverReport) -> String {
        let ntfs3g = drivers.effectiveNTFS3GPath ?? "/opt/homebrew/bin/ntfs-3g"
        let mp = chooseMountPoint(volumeName: part.volumeName, identifier: part.identifier)
        let label = sanitizeName(part.volumeName, fallback: "NTFS_Disk")
        let opts = drivers.usingFuseTForNTFS
            ? "local,allow_other,auto_xattr,big_writes,volname=\(label)"
            : "local,allow_other,auto_xattr,volname=\(label)"
        var steps: [String] = []
        if part.isMounted {
            steps.append("(diskutil unmount \(shellQuote(part.deviceNode)) || sudo umount \(shellQuote(part.mountPoint)) || true)")
        }
        if let ntfsfix = drivers.ntfsfixPath {
            steps.append("sudo \(shellQuote(ntfsfix)) -d \(shellQuote(part.deviceNode))")
        }
        steps.append("sudo mkdir -p \(shellQuote(mp))")
        steps.append("sudo \(shellQuote(ntfs3g)) \(shellQuote(part.deviceNode)) \(shellQuote(mp)) -o \(shellQuote(opts))")
        steps.append("open \(shellQuote(mp))")
        return steps.joined(separator: " && ")
    }

    static func ejectDisk(part: PartitionItem) -> (ok: Bool, message: String) {
        guard part.isExternal else {
            return (false, "系统内置磁盘不允许弹出")
        }
        if part.isMounted {
            let unm = runProcess("/usr/sbin/diskutil", ["unmount", part.deviceNode])
            if unm.code != 0 {
                let blockers = findOccupyingProcesses(mountPoint: part.mountPoint)
                if !blockers.isEmpty {
                    return (false, "无法弹出：正被「\(blockers.joined(separator: "、"))」占用，请关闭相关文件后再试")
                }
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
        let blockers = findOccupyingProcesses(mountPoint: part.mountPoint)
        if !blockers.isEmpty {
            return (false, "弹出失败：正被「\(blockers.joined(separator: "、"))」占用")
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
    @Published var ntfsTrouble: NTFSTroubleInfo? = nil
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

    func openPartitionReadOnly(_ part: PartitionItem) {
        busyID = part.identifier
        Task.detached(priority: .userInitiated) {
            let result = DiskService.openReadOnly(part: part)
            await MainActor.run {
                self.busyID = nil
                self.showToast(result.message, isError: !result.ok)
                self.refresh()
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
                } else if !result.ok && part.fsCategory == .ntfs && (
                    result.message.localizedCaseInsensitiveContains("Operation not permitted")
                        || result.message.localizedCaseInsensitiveContains("unsafe state")
                        || result.message.localizedCaseInsensitiveContains("hibernated")
                ) {
                    self.ntfsTrouble = NTFSTroubleInfo(part: part, rawError: result.message)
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
