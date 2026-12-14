#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if pgrep -x ColorLens >/dev/null; then
  echo "请先退出正在运行的拾色或预览窗口，避免快捷键冲突。未关闭任何程序。" >&2
  exit 5
fi
./scripts/build-app.sh dev
source_app=".build/ColorLens-dev.noindex/拾色.app"
target="dist/拾色开发版.app"
./scripts/check-update.sh "$target" "$source_app" com.local.ColorLens.dev
stage="$(mktemp -d dist/DevStage.XXXXXX)"
ditto "$source_app" "$stage/拾色开发版.app"
codesign --verify --strict --deep "$stage/拾色开发版.app"
if [[ -e "$target" ]]; then
  mv "$target" "$stage/previous.app"
fi
if ! mv "$stage/拾色开发版.app" "$target"; then
  if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "$target"; fi
  exit 1
fi
open "$target"
