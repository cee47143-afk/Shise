#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
echo "拾色 · 本机签名检查（只读）"
for app in /Applications/拾色.app dist/拾色开发版.app .build/ColorLens-dev.noindex/拾色.app .build/ColorLens-preview.noindex/拾色.app; do
  [[ -d "$app" ]] || continue
  echo
  echo "$app"
  plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist"
  codesign --verify --strict --deep "$app" || { echo "签名完整性异常"; continue; }
  codesign -dv "$app" 2>&1 | grep -E '^(Identifier|Signature|TeamIdentifier)='
  if codesign -dv "$app" 2>&1 | grep -q 'Signature=adhoc'; then
    echo "临时签名，更新可能需要重新授权。"
  fi
done
echo
security find-identity -p codesigning | awk '/Matching identities/{y=1;next} y && /identit.* found/{print "本机候选签名身份数量：" $1;exit}'
echo "检查只涉及应用身份，不读取或更改录屏权限。"
