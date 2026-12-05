#!/usr/bin/env python3
"""
I disk - macOS 多格式 U 盘一键读写打开工具
支持 FAT32 / ExFAT / APFS / HFS+ 原生读写，以及 NTFS / ext2 / ext3 / ext4 挂载读写。
仅使用 Python 3 标准库，无第三方 Python 依赖。
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass
import os
import plistlib
import re
import shutil
import subprocess
import sys
from typing import Optional


# 常见 Homebrew 与系统二进制路径（确保双击 .command 或非交互 shell 也能找到）
EXTRA_BIN_PATHS = [
    "/opt/homebrew/bin",
    "/opt/homebrew/sbin",
    "/usr/local/bin",
    "/usr/local/sbin",
]

# macOS 原生可直接读写的 diskutil FilesystemType / Content 标识
NATIVE_RW_FS = {
    "apfs",
    "hfs",
    "exfat",
    "msdos",
    "ms-dos",
    "ms-dos fat32",
    "ms-dos fat16",
    "ms-dos fat12",
    "fat32",
    "fat16",
}

# 需要过滤的系统辅助分区类型
IGNORED_CONTENT_TYPES = {
    "EFI",
    "Apple_APFS_ISC",
    "Apple_APFS_Recovery",
    "Apple_Boot",
    "Apple_KernelCoreDump",
    "Microsoft Reserved",
}


class Color:
    """终端 ANSI 颜色辅助类。"""

    ENABLED = sys.stdout.isatty() and os.environ.get("NO_COLOR") is None

    RESET = "\033[0m" if ENABLED else ""
    BOLD = "\033[1m" if ENABLED else ""
    DIM = "\033[2m" if ENABLED else ""
    GREEN = "\033[32m" if ENABLED else ""
    YELLOW = "\033[33m" if ENABLED else ""
    RED = "\033[31m" if ENABLED else ""
    CYAN = "\033[36m" if ENABLED else ""
    BLUE = "\033[34m" if ENABLED else ""


@dataclass
class PartitionInfo:
    """外置磁盘分区信息。"""

    identifier: str
    parent_disk: str
    device_node: str
    volume_name: str
    fs_type: str
    fs_display: str
    content: str
    size_bytes: int
    mount_point: str
    is_mounted: bool
    is_writable: bool
    protocol: str
    media_name: str

    @property
    def size_human(self) -> str:
        """返回人类可读的容量大小。"""
        return format_bytes(self.size_bytes)

    @property
    def fs_category(self) -> str:
        """归类文件系统类型：native_rw / ntfs / linux_ext / unknown。"""
        fs_lower = self.fs_type.lower().strip()
        disp_lower = self.fs_display.lower().strip()
        content_lower = self.content.lower().strip()

        if fs_lower in NATIVE_RW_FS or disp_lower in NATIVE_RW_FS:
            return "native_rw"
        if "ntfs" in fs_lower or "ntfs" in disp_lower or "windows_ntfs" in content_lower:
            return "ntfs"
        if (
            any(k in fs_lower for k in ("ext2", "ext3", "ext4"))
            or any(k in disp_lower for k in ("ext2", "ext3", "ext4"))
            or "linux" in content_lower
        ):
            return "linux_ext"
        return "unknown"


@dataclass
class DriverStatus:
    """系统文件系统驱动就绪状态。"""

    has_fuse_t: bool
    has_macfuse: bool
    ntfs_3g_path: Optional[str]
    fuse_ext2_path: Optional[str]
    ext4fuse_path: Optional[str]
    brew_path: Optional[str]

    @property
    def has_any_fuse(self) -> bool:
        return self.has_fuse_t or self.has_macfuse

    @property
    def can_write_ntfs(self) -> bool:
        return self.ntfs_3g_path is not None and self.has_any_fuse

    @property
    def can_write_ext(self) -> bool:
        return self.fuse_ext2_path is not None and self.has_any_fuse

    @property
    def can_read_ext(self) -> bool:
        return (self.fuse_ext2_path is not None or self.ext4fuse_path is not None) and self.has_any_fuse


def format_bytes(size: int) -> str:
    """将字节数格式化为易读字符串。"""
    if size <= 0:
        return "0 B"
    units = ["B", "KB", "MB", "GB", "TB"]
    value = float(size)
    for unit in units:
        if value < 1024.0 or unit == units[-1]:
            return f"{value:.1f} {unit}" if unit != "B" else f"{int(value)} B"
        value /= 1024.0
    return f"{size} B"


def find_executable(name: str) -> Optional[str]:
    """在 PATH 和常见 Homebrew 目录中查找可执行文件。"""
    search_path = os.pathsep.join(
        [os.environ.get("PATH", "")] + EXTRA_BIN_PATHS
    )
    return shutil.which(name, path=search_path)


def detect_drivers() -> DriverStatus:
    """检测当前 macOS 环境中可用的 FUSE 后端与文件系统工具。"""
    has_fuse_t = any(
        os.path.exists(p)
        for p in (
            "/Library/Application Support/fuse-t",
            "/usr/local/lib/libfuse-t.dylib",
            "/opt/homebrew/lib/libfuse-t.dylib",
        )
    )
    has_macfuse = os.path.exists("/Library/Filesystems/macfuse.fs")

    return DriverStatus(
        has_fuse_t=has_fuse_t,
        has_macfuse=has_macfuse,
        ntfs_3g_path=find_executable("ntfs-3g"),
        fuse_ext2_path=find_executable("fuse-ext2"),
        ext4fuse_path=find_executable("ext4fuse"),
        brew_path=find_executable("brew"),
    )


def run_cmd(
    cmd: list[str],
    *,
    capture: bool = True,
    check: bool = False,
) -> subprocess.CompletedProcess:
    """执行系统命令。"""
    return subprocess.run(
        cmd,
        capture_output=capture,
        text=False if capture else False,
        check=check,
    )


def run_diskutil_plist(args: list[str]) -> dict:
    """执行 diskutil 并解析其 plist 输出。"""
    proc = subprocess.run(
        ["diskutil", *args],
        capture_output=True,
        check=False,
    )
    if proc.returncode != 0:
        err = proc.stderr.decode("utf-8", errors="replace").strip()
        raise RuntimeError(err or f"diskutil {' '.join(args)} 执行失败 (code={proc.returncode})")
    return plistlib.loads(proc.stdout)


def extract_partition_ids_from_list(plist_data: dict) -> list[tuple[str, str]]:
    """
    从 `diskutil list -plist external` 的输出中提取 (parent_disk, partition_id)。
    兼容传统分区表与 APFS 容器卷。
    """
    results: list[tuple[str, str]] = []
    seen: set[str] = set()

    for disk in plist_data.get("AllDisksAndPartitions", []):
        parent = disk.get("DeviceIdentifier", "")
        # 1. 普通分区
        for part in disk.get("Partitions", []):
            pid = part.get("DeviceIdentifier")
            content = part.get("Content", "")
            if pid and content not in IGNORED_CONTENT_TYPES and pid not in seen:
                # 跳过纯粹的 APFS 容器占位（真正可挂载的是 APFSVolumes）
                if content == "Apple_APFS" and disk.get("APFSVolumes"):
                    continue
                seen.add(pid)
                results.append((parent, pid))

        # 2. APFS 卷
        for vol in disk.get("APFSVolumes", []):
            vid = vol.get("DeviceIdentifier")
            if vid and vid not in seen:
                seen.add(vid)
                results.append((parent, vid))

        # 3. 无分区表（整盘格式化，如某些大软盘/U盘格式）
        if not disk.get("Partitions") and not disk.get("APFSVolumes") and parent:
            if parent not in seen:
                seen.add(parent)
                results.append((parent, parent))

    return results


def build_partition_info(parent_disk: str, identifier: str, info_plist: dict) -> Optional[PartitionInfo]:
    """根据 `diskutil info -plist` 构造 PartitionInfo。"""
    content = info_plist.get("Content", "") or ""
    if content in IGNORED_CONTENT_TYPES:
        return None

    # 跳过未携带有效文件系统的整盘容器
    fs_type = (info_plist.get("FilesystemType") or "").strip()
    fs_display = (info_plist.get("FilesystemName") or fs_type or content or "未知格式").strip()
    if content in ("GUID_partition_scheme", "FDisk_partition_scheme", "Apple_partition_scheme"):
        return None

    mount_point = (info_plist.get("MountPoint") or "").strip()
    is_mounted = bool(mount_point)
    # WritableVolume 在已挂载时准确反映挂载点是否可写；未挂载时回退检查 Writable
    if is_mounted:
        is_writable = bool(info_plist.get("WritableVolume", False))
    else:
        is_writable = False

    vol_name = (info_plist.get("VolumeName") or "").strip() or f"未命名 ({identifier})"
    device_node = info_plist.get("DeviceNode") or f"/dev/{identifier}"

    return PartitionInfo(
        identifier=identifier,
        parent_disk=parent_disk or identifier,
        device_node=device_node,
        volume_name=vol_name,
        fs_type=fs_type,
        fs_display=fs_display,
        content=content,
        size_bytes=int(info_plist.get("TotalSize") or info_plist.get("Size") or 0),
        mount_point=mount_point,
        is_mounted=is_mounted,
        is_writable=is_writable,
        protocol=(info_plist.get("BusProtocol") or "外置存储").strip(),
        media_name=(info_plist.get("MediaName") or "").strip(),
    )


def list_external_partitions() -> list[PartitionInfo]:
    """扫描并返回所有外置 U 盘/移动硬盘分区。"""
    list_plist = run_diskutil_plist(["list", "-plist", "external"])
    candidates = extract_partition_ids_from_list(list_plist)

    partitions: list[PartitionInfo] = []
    for parent_disk, pid in candidates:
        try:
            info = run_diskutil_plist(["info", "-plist", pid])
        except RuntimeError:
            continue
        pinfo = build_partition_info(parent_disk, pid, info)
        if pinfo is not None:
            partitions.append(pinfo)
    return partitions


def sanitize_volume_name(name: str, fallback: str) -> str:
    """清洗卷名以安全用于 /Volumes 挂载点路径。"""
    cleaned = re.sub(r'[/:\\*?\"<>|]+', "_", name).strip()
    if not cleaned or cleaned in (".", ".."):
        return fallback
    return cleaned


def choose_mount_point(volume_name: str, identifier: str) -> str:
    """在 /Volumes 下选择一个不冲突的挂载目录。"""
    base_name = sanitize_volume_name(volume_name, f"udisk_{identifier}")
    candidate = os.path.join("/Volumes", base_name)
    if not os.path.exists(candidate):
        return candidate
    idx = 1
    while os.path.exists(f"{candidate}_{idx}"):
        idx += 1
    return f"{candidate}_{idx}"


def open_in_finder(path: str) -> None:
    """在 macOS Finder 中打开指定目录。"""
    subprocess.run(["open", path], check=False)


def unmount_device(device_node: str, mount_point: str = "") -> bool:
    """尝试卸载分区（优先 diskutil，若为 FUSE 挂载则回退 sudo umount）。"""
    proc = subprocess.run(
        ["diskutil", "unmount", device_node],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode == 0:
        return True

    target = mount_point or device_node
    print(f"{Color.YELLOW}提示：正在使用管理员权限卸载 {target}...{Color.RESET}")
    proc2 = subprocess.run(["sudo", "umount", target], check=False)
    return proc2.returncode == 0


def mount_and_open_partition(part: PartitionInfo, drivers: DriverStatus) -> bool:
    """
    核心逻辑：根据分区格式，以可读写模式挂载并在 Finder 中打开。
    """
    cat = part.fs_category

    # 情况 1：原生读写格式（FAT32 / ExFAT / APFS / HFS+）
    if cat == "native_rw":
        if part.is_mounted and part.is_writable:
            print(f"{Color.GREEN}✓ 分区 {part.volume_name} 已处于可读写状态，正在打开 Finder...{Color.RESET}")
            open_in_finder(part.mount_point)
            return True

        print(f"{Color.CYAN}正在挂载原生格式 ({part.fs_display}) 分区 {part.device_node}...{Color.RESET}")
        proc = subprocess.run(["diskutil", "mount", part.device_node], capture_output=True, text=True)
        if proc.returncode != 0:
            print(f"{Color.RED}挂载失败：{proc.stderr.strip() or proc.stdout.strip()}{Color.RESET}")
            return False

        # 重新查询挂载点
        info = run_diskutil_plist(["info", "-plist", part.identifier])
        mp = (info.get("MountPoint") or "").strip()
        if mp:
            print(f"{Color.GREEN}✓ 挂载成功：{mp}（可读写）{Color.RESET}")
            open_in_finder(mp)
            return True
        print(f"{Color.RED}挂载似乎成功但未找到挂载点。{Color.RESET}")
        return False

    # 情况 2：NTFS 格式
    if cat == "ntfs":
        if part.is_mounted and part.is_writable:
            print(f"{Color.GREEN}✓ NTFS 分区 {part.volume_name} 当前已可读写，正在打开 Finder...{Color.RESET}")
            open_in_finder(part.mount_point)
            return True

        if not drivers.can_write_ntfs:
            print(f"{Color.RED}✗ 无法以读写模式挂载 NTFS：缺少必要驱动。{Color.RESET}")
            print_ntfs_install_guide(drivers)
            return False

        # macOS 默认会把 NTFS 挂载为只读，需要先卸载再由 ntfs-3g 接管
        if part.is_mounted:
            print(f"{Color.CYAN}检测到 NTFS 当前为只读挂载，正在卸载只读挂载点...{Color.RESET}")
            if not unmount_device(part.device_node, part.mount_point):
                print(f"{Color.RED}卸载原只读挂载失败，请确保没有程序或 Finder 窗口正在占用该 U 盘。{Color.RESET}")
                return False

        mount_point = choose_mount_point(part.volume_name, part.identifier)
        vol_label = sanitize_volume_name(part.volume_name, "NTFS_Disk")
        print(f"{Color.CYAN}正在使用 ntfs-3g 以读写模式挂载到 {mount_point}（可能需要输入 Mac 登录密码）...{Color.RESET}")

        subprocess.run(["sudo", "mkdir", "-p", mount_point], check=False)
        cmd = [
            "sudo",
            drivers.ntfs_3g_path,
            part.device_node,
            mount_point,
            "-o",
            f"local,allow_other,auto_xattr,volname={vol_label}",
        ]
        proc = subprocess.run(cmd, check=False)
        if proc.returncode == 0:
            print(f"{Color.GREEN}✓ NTFS 读写挂载成功！正在打开 Finder...{Color.RESET}")
            open_in_finder(mount_point)
            return True

        # 挂载失败时清理空目录
        subprocess.run(["sudo", "rmdir", mount_point], capture_output=True, check=False)
        print(f"{Color.RED}✗ ntfs-3g 挂载失败（退出码 {proc.returncode}）。{Color.RESET}")
        return False

    # 情况 3：Linux ext2 / ext3 / ext4 格式
    if cat == "linux_ext":
        if part.is_mounted:
            print(f"{Color.GREEN}✓ 分区已挂载在 {part.mount_point}，正在打开 Finder...{Color.RESET}")
            open_in_finder(part.mount_point)
            return True

        if drivers.can_write_ext and drivers.fuse_ext2_path:
            mount_point = choose_mount_point(part.volume_name, part.identifier)
            print(f"{Color.CYAN}正在使用 fuse-ext2 以读写模式挂载 {part.device_node} -> {mount_point}...{Color.RESET}")
            subprocess.run(["sudo", "mkdir", "-p", mount_point], check=False)
            proc = subprocess.run(
                ["sudo", drivers.fuse_ext2_path, part.device_node, mount_point, "-o", "rw+"],
                check=False,
            )
            if proc.returncode == 0:
                print(f"{Color.GREEN}✓ Linux ext 分区读写挂载成功！正在打开 Finder...{Color.RESET}")
                open_in_finder(mount_point)
                return True
            subprocess.run(["sudo", "rmdir", mount_point], capture_output=True, check=False)
            print(f"{Color.RED}✗ fuse-ext2 挂载失败。{Color.RESET}")
            return False

        if drivers.can_read_ext and drivers.ext4fuse_path:
            mount_point = choose_mount_point(part.volume_name, part.identifier)
            print(f"{Color.YELLOW}提示：当前仅检测到 ext4fuse（只读驱动），将以只读模式挂载...{Color.RESET}")
            subprocess.run(["sudo", "mkdir", "-p", mount_point], check=False)
            proc = subprocess.run(
                ["sudo", drivers.ext4fuse_path, part.device_node, mount_point, "-o", "allow_other"],
                check=False,
            )
            if proc.returncode == 0:
                print(f"{Color.GREEN}✓ 已只读挂载到 {mount_point}，正在打开 Finder...{Color.RESET}")
                open_in_finder(mount_point)
                return True
            subprocess.run(["sudo", "rmdir", mount_point], capture_output=True, check=False)
            print(f"{Color.RED}✗ ext4fuse 挂载失败。{Color.RESET}")
            return False

        print(f"{Color.RED}✗ 无法挂载 Linux ext 分区：macOS 原生不支持 ext2/ext3/ext4。{Color.RESET}")
        print_ext_install_guide(drivers)
        return False

    # 情况 4：未知格式，尝试交由 diskutil 默认挂载
    print(f"{Color.YELLOW}未知格式 ({part.fs_display})，尝试调用系统默认挂载...{Color.RESET}")
    proc = subprocess.run(["diskutil", "mount", part.device_node], capture_output=True, text=True)
    if proc.returncode == 0:
        info = run_diskutil_plist(["info", "-plist", part.identifier])
        mp = (info.get("MountPoint") or "").strip()
        if mp:
            open_in_finder(mp)
            return True
    print(f"{Color.RED}无法识别或挂载该格式：{proc.stderr.strip()}{Color.RESET}")
    return False


def eject_partition_or_disk(part: PartitionInfo) -> bool:
    """安全卸载并弹出 U 盘。"""
    if part.is_mounted:
        if not unmount_device(part.device_node, part.mount_point):
            print(f"{Color.RED}卸载 {part.volume_name} 失败，请关闭正在使用该 U 盘的文件后重试。{Color.RESET}")
            return False

    parent_node = f"/dev/{part.parent_disk}"
    proc = subprocess.run(["diskutil", "eject", parent_node], capture_output=True, text=True)
    if proc.returncode == 0:
        print(f"{Color.GREEN}✓ 已安全弹出磁盘 {parent_node}，现在可以拔出 U 盘。{Color.RESET}")
        return True
    print(f"{Color.YELLOW}分区已卸载，但整盘弹出提示：{proc.stderr.strip() or proc.stdout.strip()}{Color.RESET}")
    return False


def print_ntfs_install_guide(drivers: DriverStatus) -> None:
    """打印 NTFS 驱动安装指引。"""
    print(f"\n{Color.BOLD}NTFS 写入驱动安装指南：{Color.RESET}")
    if not drivers.brew_path:
        print("  1. 请先安装 Homebrew: https://brew.sh")
    if not drivers.has_any_fuse:
        print(f"  • 安装 FUSE 后端（macFUSE）:")
        print(f"    {Color.CYAN}brew install --cask macfuse{Color.RESET}")
    if not drivers.ntfs_3g_path:
        print(f"  • 安装 ntfs-3g 驱动:")
        print(f"    {Color.CYAN}brew tap gromgit/homebrew-fuse && brew trust gromgit/fuse && brew install ntfs-3g-mac{Color.RESET}")
    print()


def print_ext_install_guide(drivers: DriverStatus) -> None:
    """打印 Linux ext 分区驱动安装指引。"""
    print(f"\n{Color.BOLD}Linux ext2/ext3/ext4 驱动安装指南：{Color.RESET}")
    if not drivers.has_any_fuse:
        print(f"  • 安装 FUSE 后端:")
        print(f"    {Color.CYAN}brew install --cask fuse-t{Color.RESET}")
    print(f"  • 安装只读支持 (ext4fuse) 或读写支持 (fuse-ext2):")
    print(f"    {Color.CYAN}brew tap gromgit/homebrew-fuse && brew install ext4fuse{Color.RESET}")
    print()


def print_doctor(drivers: DriverStatus) -> None:
    """打印环境检查报告。"""
    print(f"\n{Color.BOLD}=== I disk 环境与驱动检查 ==={Color.RESET}")
    items = [
        ("Homebrew", bool(drivers.brew_path), drivers.brew_path or "未安装"),
        ("FUSE-T (推荐免内核扩展)", drivers.has_fuse_t, "已就绪" if drivers.has_fuse_t else "未安装"),
        ("macFUSE (传统内核扩展)", drivers.has_macfuse, "已就绪" if drivers.has_macfuse else "未安装"),
        ("ntfs-3g (NTFS 读写)", bool(drivers.ntfs_3g_path), drivers.ntfs_3g_path or "未安装"),
        ("fuse-ext2 (ext2/3/4 读写)", bool(drivers.fuse_ext2_path), drivers.fuse_ext2_path or "未安装"),
        ("ext4fuse (ext4 只读)", bool(drivers.ext4fuse_path), drivers.ext4fuse_path or "未安装"),
    ]
    for name, ok, detail in items:
        badge = f"{Color.GREEN}✓{Color.RESET}" if ok else f"{Color.DIM}✗{Color.RESET}"
        print(f"  {badge} {name:<28} {Color.DIM}{detail}{Color.RESET}")

    print("\n当前可写能力总结：")
    print(f"  • FAT32 / ExFAT / APFS / HFS+ : {Color.GREEN}原生支持读写{Color.RESET}")
    ntfs_msg = f"{Color.GREEN}支持读写{Color.RESET}" if drivers.can_write_ntfs else f"{Color.YELLOW}仅系统只读（需安装 FUSE + ntfs-3g）{Color.RESET}"
    print(f"  • NTFS (Windows)              : {ntfs_msg}")
    if drivers.can_write_ext:
        ext_msg = f"{Color.GREEN}支持读写 (fuse-ext2){Color.RESET}"
    elif drivers.can_read_ext:
        ext_msg = f"{Color.YELLOW}仅只读 (ext4fuse){Color.RESET}"
    else:
        ext_msg = f"{Color.RED}暂不支持（需安装 FUSE + ext4fuse/fuse-ext2）{Color.RESET}"
    print(f"  • ext2 / ext3 / ext4 (Linux)  : {ext_msg}")

    if not drivers.can_write_ntfs:
        print_ntfs_install_guide(drivers)


def print_partitions_table(partitions: list[PartitionInfo]) -> None:
    """打印外置 U 盘分区列表。"""
    if not partitions:
        print(f"\n{Color.YELLOW}未检测到外置 U 盘或移动硬盘，请插入后重试。{Color.RESET}\n")
        return

    print(f"\n{Color.BOLD}检测到以下外置存储分区：{Color.RESET}")
    print(f"{'编号':<4} {'设备':<10} {'卷名':<18} {'格式':<16} {'容量':<10} {'状态'}")
    print("-" * 78)
    for idx, p in enumerate(partitions, start=1):
        if p.is_mounted:
            rw_tag = f"{Color.GREEN}可读写{Color.RESET}" if p.is_writable else f"{Color.YELLOW}只读{Color.RESET}"
            status = f"已挂载 ({rw_tag}) -> {p.mount_point}"
        else:
            status = f"{Color.DIM}未挂载{Color.RESET}"
        vol_short = p.volume_name[:16] + ".." if len(p.volume_name) > 18 else p.volume_name
        fs_short = p.fs_display[:14] + ".." if len(p.fs_display) > 16 else p.fs_display
        print(f"[{idx}]  {p.identifier:<10} {vol_short:<18} {fs_short:<16} {p.size_human:<10} {status}")
    print()


def interactive_loop() -> int:
    """交互式终端菜单。"""
    print(f"{Color.BOLD}{Color.CYAN}========================================{Color.RESET}")
    print(f"{Color.BOLD}{Color.CYAN}   I disk - macOS 多格式 U 盘读写工具   {Color.RESET}")
    print(f"{Color.BOLD}{Color.CYAN}========================================{Color.RESET}")

    while True:
        drivers = detect_drivers()
        try:
            partitions = list_external_partitions()
        except RuntimeError as exc:
            print(f"{Color.RED}读取磁盘列表失败：{exc}{Color.RESET}")
            return 1

        print_partitions_table(partitions)
        print("操作选项：")
        if partitions:
            print(f"  {Color.BOLD}1-{len(partitions)}{Color.RESET} : 以读写模式挂载并在 Finder 中打开对应分区")
            print(f"  {Color.BOLD}e <编号>{Color.RESET} : 安全弹出对应 U 盘（例如 e 1）")
        print(f"  {Color.BOLD}r{Color.RESET} : 刷新 U 盘列表")
        print(f"  {Color.BOLD}d{Color.RESET} : 检查系统驱动环境 (Doctor)")
        print(f"  {Color.BOLD}q{Color.RESET} : 退出")

        try:
            choice = input("\n请输入指令 > ").strip()
        except (EOFError, KeyboardInterrupt):
            print("\n已退出。")
            return 0

        if not choice or choice.lower() == "r":
            continue
        if choice.lower() in ("q", "quit", "exit"):
            print("再见！")
            return 0
        if choice.lower() == "d":
            print_doctor(drivers)
            continue

        if choice.lower().startswith("e"):
            parts = choice.split()
            if len(parts) == 2 and parts[1].isdigit():
                idx = int(parts[1]) - 1
                if 0 <= idx < len(partitions):
                    eject_partition_or_disk(partitions[idx])
                    continue
            print(f"{Color.YELLOW}用法示例：e 1{Color.RESET}")
            continue

        if choice.isdigit():
            idx = int(choice) - 1
            if 0 <= idx < len(partitions):
                mount_and_open_partition(partitions[idx], drivers)
                continue

        print(f"{Color.YELLOW}无效输入，请重新选择。{Color.RESET}")


def build_parser() -> argparse.ArgumentParser:
    """构建命令行参数解析器。"""
    parser = argparse.ArgumentParser(
        prog="udisk.py",
        description="I disk - macOS 多格式 U 盘一键读写打开工具",
    )
    sub = parser.add_subparsers(dest="command")
    sub.add_parser("list", help="列出所有外置 U 盘分区及状态")
    sub.add_parser("doctor", help="检查 FUSE / ntfs-3g / ext 驱动状态")

    open_p = sub.add_parser("open", help="以读写模式挂载并打开指定分区")
    open_p.add_argument("identifier", help="分区标识符，例如 disk4s1")

    eject_p = sub.add_parser("eject", help="安全弹出指定分区所在的 U 盘")
    eject_p.add_argument("identifier", help="分区标识符，例如 disk4s1")
    return parser


def main(argv: Optional[list[str]] = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)

    if args.command is None:
        return interactive_loop()

    drivers = detect_drivers()
    if args.command == "doctor":
        print_doctor(drivers)
        return 0

    partitions = list_external_partitions()
    if args.command == "list":
        print_partitions_table(partitions)
        return 0

    target = next(
        (p for p in partitions if p.identifier == args.identifier or p.device_node == args.identifier),
        None,
    )
    if target is None:
        print(f"{Color.RED}未找到外置分区：{args.identifier}{Color.RESET}")
        return 1

    if args.command == "open":
        return 0 if mount_and_open_partition(target, drivers) else 1
    if args.command == "eject":
        return 0 if eject_partition_or_disk(target) else 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
