#!/bin/bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$PROJECT_DIR/.build"
DIST_DIR="$PROJECT_DIR/dist"
mode="${1:-preview}"
identity="${COLORLENS_SIGN_IDENTITY:-}"
case "$mode" in
  preview) ;;
  dev)
    identity="${COLORLENS_DEV_SHA1:-}"
    if ! [[ "$identity" =~ ^[0-9A-Fa-f]{40}$ ]] ||
       ! security find-identity -p codesigning | grep -Fi "$identity" >/dev/null; then
      echo "缺少本机开发签名。请先查看本地签名说明。未生成或替换应用。" >&2
      exit 4
    fi ;;
  release)
    [[ -n "$identity" && "$identity" != "-" ]] || { echo "正式候选包需要 Developer ID Application 签名。" >&2; exit 4; } ;;
  *) echo "用法：$0 preview|dev|release" >&2; exit 2 ;;
esac
PRODUCT_DIR="$BUILD_DIR/ColorLens-$mode.noindex"
APP_DIR="$PRODUCT_DIR/拾色.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
APP_VERSION="$(/usr/bin/plutil -extract CFBundleShortVersionString raw "$PROJECT_DIR/Resources/Info.plist")"
ARCHIVE_PATH="$DIST_DIR/拾色-$APP_VERSION-$mode.zip"

cd "$PROJECT_DIR"
swift build -c release --arch arm64
swift build -c release --arch x86_64

ARM_BIN_DIR="$(swift build -c release --arch arm64 --show-bin-path)"
X86_BIN_DIR="$(swift build -c release --arch x86_64 --show-bin-path)"

/bin/rm -rf "$APP_DIR" "$ICONSET_DIR"
/bin/mkdir -p "$PRODUCT_DIR" "$DIST_DIR"
/bin/mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$ICONSET_DIR"
/usr/bin/lipo -create \
    "$ARM_BIN_DIR/ColorLens" \
    "$X86_BIN_DIR/ColorLens" \
    -output "$MACOS_DIR/ColorLens"
/bin/cp "$PROJECT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

for size in 16 32 128 256 512; do
    /usr/bin/sips -s format png -z "$size" "$size" "$PROJECT_DIR/Resources/AppIcon.svg" \
        --out "$ICONSET_DIR/icon_${size}x${size}.png" >/dev/null
    double_size=$((size * 2))
    /usr/bin/sips -s format png -z "$double_size" "$double_size" "$PROJECT_DIR/Resources/AppIcon.svg" \
        --out "$ICONSET_DIR/icon_${size}x${size}@2x.png" >/dev/null
done

/usr/bin/iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
case "$mode" in
  preview|dev)
    plutil -replace CFBundleIdentifier -string "com.local.ColorLens.$mode" "$CONTENTS_DIR/Info.plist"
    for key in CFBundleName CFBundleDisplayName; do
      plutil -replace "$key" -string "拾色（${mode}）" "$CONTENTS_DIR/Info.plist"
    done
    if [[ "$mode" == dev ]]; then
      req="identifier \"com.local.ColorLens.dev\" and anchor = H\"$identity\""
      codesign -f --timestamp=none -s "$identity" -r="designated => $req" "$APP_DIR"
      codesign --verify --all-architectures -R="$req" "$APP_DIR"
    else
      echo "仅供界面预览，临时签名不可用于升级。" >&2
      codesign -f -s - "$APP_DIR"
    fi ;;
  release)
    codesign -f --options runtime --timestamp -s "$identity" "$APP_DIR"
    codesign --verify --all-architectures -R='identifier "com.local.ColorLens" and anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$APP_DIR"
    echo "发布候选包尚未公证，请勿直接分发。" >&2 ;;
esac
codesign --verify --all-architectures --deep --strict "$APP_DIR"

if [ -f "$ARCHIVE_PATH" ]; then
    PREVIOUS_ARCHIVE_DIR="$(mktemp -d "$BUILD_DIR/PreviousArchive.XXXXXX")"
    /bin/mv "$ARCHIVE_PATH" "$PREVIOUS_ARCHIVE_DIR/"
fi
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" "$ARCHIVE_PATH"

echo "$APP_DIR"
echo "$ARCHIVE_PATH"
