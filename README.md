# I disk

一个极简、零第三方 Python 依赖的 **macOS 多格式 U 盘一键读写打开工具**。  
自动识别插入的外置 U 盘 / 移动硬盘格式，一键以**可读写模式**挂载并在 Finder 中打开，也支持安全弹出。

## 支持的文件系统格式

| 文件系统 | 常见来源 | macOS 默认状态 | 本工具支持情况 | 所需外部驱动 |
| :--- | :--- | :--- | :--- | :--- |
| **ExFAT / FAT32 / FAT16** | 通用 U 盘 | 原生读写 | ✅ 一键挂载并打开 | 无需额外驱动 |
| **APFS / HFS+** | macOS 硬盘 | 原生读写 | ✅ 一键挂载并打开 | 无需额外驱动 |
| **NTFS** | Windows U 盘 / 硬盘 | 仅只读 | ✅ 卸载只读后以读写模式挂载 | `FUSE-T` (或 `macFUSE`) + `ntfs-3g` |
| **ext2 / ext3 / ext4** | Linux U 盘 / 硬盘 | 不支持 | ✅ 挂载并打开（`fuse-ext2` 可读写 / `ext4fuse` 只读） | `FUSE-T` (或 `macFUSE`) + `fuse-ext2` / `ext4fuse` |

## 快速开始

### 方式一：双击启动（推荐新手）

1. 克隆或下载本项目到本地：
   ```bash
   git clone https://github.com/ericfillmore/I-disk.git
   cd I-disk
   ```
2. 首次使用给启动脚本加执行权限（如果直接下载 ZIP 可能需要）：
   ```bash
   chmod +x start.command udisk.py
   ```
3. 直接在 Finder 中双击 **`start.command`** 即可打开交互式菜单。

### 方式二：命令行使用

```bash
# 进入交互式菜单
python3 udisk.py

# 仅列出当前外置 U 盘分区和读写状态
python3 udisk.py list

# 检查系统驱动环境（FUSE / ntfs-3g / ext4）
python3 udisk.py doctor

# 直接挂载并打开指定分区（例如 disk4s1）
python3 udisk.py open disk4s1

# 安全弹出指定分区所在的 U 盘
python3 udisk.py eject disk4s1
```

## 安装 NTFS / Linux ext 读写驱动（按需）

如果只需要读写 **FAT32 / ExFAT / APFS / HFS+**，**无需安装任何驱动**，直接运行即可。

如果需要写入 **Windows NTFS** 格式 U 盘，可通过 [Homebrew](https://brew.sh) 安装开源驱动：

```bash
# 1. 安装 FUSE 后端（推荐 FUSE-T，无需关闭 Apple Silicon 系统安全性 / 无需内核扩展）
brew install --cask fuse-t

# 2. 安装 ntfs-3g 驱动
brew tap gromgit/homebrew-fuse
brew install ntfs-3g-mac
```

> 如果需要读取 Linux **ext4** 格式，可额外安装：
> ```bash
> brew install ext4fuse
> ```

安装完成后，运行 `python3 udisk.py doctor` 即可确认驱动是否就绪。

## 设计特点

- **零外部 Python 依赖**：仅使用 macOS 自带 Python 3 标准库（`plistlib`、`subprocess`、`argparse` 等）。
- **准确解析磁盘信息**：基于 `diskutil list -plist external` 与 `diskutil info -plist` 结构化解析，避免卷名含空格、中文或特殊字符时出错。
- **安全第一**：
  - 自动过滤 `EFI`、`Apple_APFS_Recovery` 等系统隐藏分区，防止误操作。
  - 挂载前自动清洗卷名并处理 `/Volumes` 挂载点冲突。
  - 提供一键安全卸载/弹出功能（`e <编号>`）。

## 运行测试

```bash
python3 -m unittest discover -s tests -v
```

## License

[MIT](LICENSE)
