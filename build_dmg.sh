#!/bin/bash
# 一键打包 I disk 为 macOS .app 应用和 .dmg 安装镜像
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
DIST_DIR="$ROOT_DIR/dist"
STAGING_DIR="$DIST_DIR/dmg_staging"
APP_NAME="I disk.app"
APP_PATH="$DIST_DIR/$APP_NAME"
DMG_PATH="$DIST_DIR/I-disk.dmg"

rm -rf "$APP_PATH" "$STAGING_DIR" "$DMG_PATH"
mkdir -p "$DIST_DIR" "$STAGING_DIR"

# 1. 使用系统自带 osacompile 生成原生 .app 启动器
TMP_SCPT="$(mktemp /tmp/idisk.XXXXXX)"
cat << 'EOF' > "$TMP_SCPT"
on run
    set appScript to (POSIX path of (path to me)) & "Contents/Resources/udisk.py"
    tell application "Terminal"
        activate
        do script "/usr/bin/python3 " & quoted form of appScript
    end tell
end run
EOF

osacompile -o "$APP_PATH" "$TMP_SCPT"
rm -f "$TMP_SCPT"

# 2. 将核心脚本嵌入 .app 包内，使其脱离源码目录也能独立运行
cp "$ROOT_DIR/udisk.py" "$APP_PATH/Contents/Resources/udisk.py"
chmod +x "$APP_PATH/Contents/Resources/udisk.py"

# 3. 准备 DMG 镜像内容（包含 .app、Applications 快捷方式、README）
cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"
cp "$ROOT_DIR/README.md" "$STAGING_DIR/README.md"

# 4. 生成压缩的 .dmg 镜像
hdiutil create \
    -volname "I disk" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH"

rm -rf "$STAGING_DIR"

echo "✓ 打包完成："
echo "  - 应用包: $APP_PATH"
echo "  - 镜像包: $DMG_PATH"
