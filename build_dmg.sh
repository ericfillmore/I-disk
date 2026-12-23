#!/bin/bash
# 一键编译原生 SwiftUI 桌面端并打包为 I disk.app 与 I-disk.dmg
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
DIST_DIR="$ROOT_DIR/dist"
STAGING_DIR="$DIST_DIR/dmg_staging"
APP_NAME="I disk.app"
APP_PATH="$DIST_DIR/$APP_NAME"
CONTENTS_DIR="$APP_PATH/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICONSET_DIR="$DIST_DIR/AppIcon.iconset"
DMG_PATH="$DIST_DIR/I-disk.dmg"

rm -rf "$APP_PATH" "$STAGING_DIR" "$ICONSET_DIR" "$DMG_PATH"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$STAGING_DIR" "$ICONSET_DIR"

echo "1/4 正在编译原生 SwiftUI 桌面端..."
mkdir -p /tmp/swift_mod_cache
swiftc -O -parse-as-library \
    -module-cache-path /tmp/swift_mod_cache \
    -framework SwiftUI \
    -framework AppKit \
    -framework DiskArbitration \
    "$ROOT_DIR/macos_app/DiskCore.swift" \
    "$ROOT_DIR/macos_app/IDiskApp.swift" \
    -o "$MACOS_DIR/I disk"

echo "2/4 正在生成 App 图标..."
BASE_PNG="$DIST_DIR/AppIcon_1024.png"
swift -module-cache-path /tmp/swift_mod_cache "$ROOT_DIR/macos_app/make_icon.swift" "$BASE_PNG"

for sz in 16 32 128 256 512; do
    sips -z "$sz" "$sz" "$BASE_PNG" --out "$ICONSET_DIR/icon_${sz}x${sz}.png" >/dev/null
    sz2=$((sz * 2))
    sips -z "$sz2" "$sz2" "$BASE_PNG" --out "$ICONSET_DIR/icon_${sz}x${sz}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
rm -rf "$ICONSET_DIR" "$BASE_PNG"

echo "3/4 正在写入 Info.plist..."
cat << 'EOF' > "$CONTENTS_DIR/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>I disk</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.ericfillmore.idisk</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>I disk</string>
    <key>CFBundleDisplayName</key>
    <string>I disk</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.1.0</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

# 若本机存在 ntfs-3g 与 FUSE-T，自动打包免内核扩展的 ntfs-3g-fuset 到 App Resources
NTFS3G_SRC="$(command -v ntfs-3g || ([ -x /opt/homebrew/bin/ntfs-3g ] && echo /opt/homebrew/bin/ntfs-3g) || true)"
FUSET_LIB=""
for cand in "/usr/local/lib/libfuse-t.dylib" "/Library/Application Support/fuse-t/lib/libfuse-t.dylib" "/opt/homebrew/lib/libfuse-t.dylib"; do
    if [ -f "$cand" ]; then
        FUSET_LIB="$cand"
        break
    fi
done
if [ -n "$NTFS3G_SRC" ] && [ -n "$FUSET_LIB" ]; then
    echo "   已检测到 FUSE-T，正在嵌入免内核扩展版 ntfs-3g-fuset..."
    cp "$NTFS3G_SRC" "$RESOURCES_DIR/ntfs-3g-fuset"
    chmod 755 "$RESOURCES_DIR/ntfs-3g-fuset"
    install_name_tool -change /usr/local/lib/libfuse.2.dylib "$FUSET_LIB" "$RESOURCES_DIR/ntfs-3g-fuset"
    codesign --force --sign - "$RESOURCES_DIR/ntfs-3g-fuset"
fi

# Ad-hoc 签名以保证本地双击可直接启动
codesign --force --deep --sign - "$APP_PATH"

echo "4/4 正在生成 I-disk.dmg 安装镜像..."
cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"
cp "$ROOT_DIR/README.md" "$STAGING_DIR/README.md"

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
