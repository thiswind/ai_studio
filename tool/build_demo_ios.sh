#!/bin/zsh
# 给演示机（老板的 iPhone）构建一份带密钥的看唱改，装完立刻清掉带密钥的产物。
#
# 用法（在 ai_studio/ 目录下）：
#   ./tool/build_demo_ios.sh [设备 UDID]      默认装到 iPhone 12 Pro Max
#
# 密钥来源：demo_config.json（已 gitignore，不入库）。格式：
#   { "DEMO_BASE_URL": "https://.../v1", "DEMO_API_KEY": "sk-...",
#     "DEMO_VISION": "...", "DEMO_EDIT": "..." }
#
# 三道闸：
#   1. 构建前清 build/ 和 .dart_tool/（避免旧产物混入）
#   2. 装完立刻把 build/ 和 .dart_tool/ 移走（密钥会编进二进制，留在磁盘上就是残留）
#   3. release/ 目录永远只放不带密钥的 Android APK（见 build_release_apk.sh）
set -euo pipefail

cd "$(dirname "$0")/.."
UDID="${1:-00008101-001E64C60C93001E}"
CFG="demo_config.json"
STASH="$HOME/Desktop/_待删除/ai_studio_demo_build_$(date +%Y%m%d-%H%M%S)"

if [[ ! -f "$CFG" ]]; then
  echo "缺 $CFG。复制 demo_config.example.json 改名后填上密钥。" >&2
  exit 1
fi

echo "→ 清理旧产物"
mkdir -p "$STASH"
for d in build .dart_tool; do
  [[ -d "$d" ]] && mv "$d" "$STASH/" && echo "  移走 $d"
done

echo "→ 构建（带密钥，只给这台设备）"
flutter build ios --release --dart-define-from-file="$CFG"

echo "→ 安装到 $UDID"
xcrun devicectl device install app --device "$UDID" build/ios/iphoneos/Runner.app

echo "→ 启动（手机锁屏会失败，不影响安装，解锁后手动打开即可）"
xcrun devicectl device process launch --device "$UDID" ynu.madt.aiStudio || echo "  启动未成功：请解锁手机后手动打开"

echo "→ 清掉带密钥的产物"
for d in build .dart_tool; do
  [[ -d "$d" ]] && mv "$d" "$STASH/" && echo "  移走 $d"
done
echo "✓ 完成。带密钥的产物已隔离到 $STASH（可人工删除）。"
