#!/bin/bash
set -euo pipefail
old="${1:?installed app path required}"
new="${2:?replacement path required}"
id="${3:-com.local.ColorLens}"
case "$id" in com.local.ColorLens|com.local.ColorLens.dev) ;; *) exit 2;; esac
check_app() {
  codesign --verify --all-architectures --deep --strict "$1"
  [[ "$(plutil -extract CFBundleIdentifier raw "$1/Contents/Info.plist")" == "$id" ]] || {
    echo "应用标识不匹配，已停止。" >&2
    exit 2
  }
  codesign --verify --all-architectures -R="identifier \"$id\"" "$1"
}
check_app "$new"
if [[ ! -e "$old" ]]; then
  echo "首次安装，没有可比较的旧版。"
  exit 0
fi
check_app "$old"
if cmp -s "$old/Contents/MacOS/ColorLens" "$new/Contents/MacOS/ColorLens"; then
  echo "主程序完全相同，不能据此判断跨版本授权。"
  exit 0
fi
check_identity() {
  local req
  req="$(codesign -d -r- "$1" 2>&1 | sed -n 's/^designated => //p')"
  [[ -n "$req" && "$req" != *cdhash* && ( "$req" == *anchor* || "$req" == *"certificate root = H"* ) ]] &&
    codesign --verify --all-architectures --strict -R="$req" "$2"
}
if ! check_identity "$old" "$new" || ! check_identity "$new" "$old"; then
  echo "停止更新：临时签名或签名身份不匹配。保留旧版，不重置权限。" >&2
  exit 3
fi
echo "双向签名身份检查通过。仍需实际验证实时取色。"
