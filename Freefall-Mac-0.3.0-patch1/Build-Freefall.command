#!/bin/bash
# Build from the inspected local sources. Never invoke the upstream download installer.
set -eu
umask 077
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
fail() { printf '\n%s\n' "$1" >&2; exit 1; }
[ "$(uname -s)" = Darwin ] || fail '此脚本仅支持 macOS。'
[ "$(uname -m)" = arm64 ] || fail '请使用 Apple 芯片的 Mac。如果正在用 Rosetta 运行终端，请切换回原生终端。'
version="$(sw_vers -productVersion)"
[ "${version%%.*}" -ge 14 ] || fail '需要 macOS 14 Sonoma 或更高版本。'
xcode-select -p >/dev/null 2>&1 || fail '请先在终端运行 xcode-select --install，安装完成后重试。'
swift_major="$(xcrun swift --version 2>/dev/null | sed -n 's/.*Swift version \([0-9]*\)\..*/\1/p' | head -1)"
[ "${swift_major:-0}" -ge 6 ] || fail '请更新 Apple 命令行开发工具，需要 Swift 6 或更高版本。'
if ! command -v uv >/dev/null 2>&1; then
  found=0
  for py in python3.13 python3.12 python3.11 python3; do
    if command -v "$py" >/dev/null 2>&1 && "$py" -c 'import sys;sys.exit(sys.version_info<(3,11))' 2>/dev/null; then
      found=1
      break
    fi
  done
  [ "$found" -eq 1 ] || fail '请先安装 Python 3.12 或 3.13，或安装 uv。详见中文说明。'
fi
if pgrep -x Freefall >/dev/null 2>&1; then
  fail '请先退出正在运行的 Freefall，再重新执行。'
fi
printf '\n%s\n' '正在构建 Freefall 的本地修订版。依赖下载和 Swift 编译可能需要几分钟。'
unset FREEFALL_SIGN_ID FREEFALL_LOCAL_SIGN FREEFALL_CONFIG
# A local ad-hoc signature avoids creating a new keychain or a login item.
FREEFALL_SIGNING=adhoc /bin/sh scripts/install.sh
app="$PWD/app/build/Freefall.app"
codesign --verify --strict "$app"
printf '\n%s\n%s\n' '构建和本地签名验证通过。请保留整个文件夹，首次使用建议选择 Demo。' "$app"
# Reveal the bundle without starting screen capture or requesting permissions.
open -R "$app"
