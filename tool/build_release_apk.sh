#!/bin/zsh
# 给学生构建不带任何密钥的 Android APK，并放进仓库根的 release/ 目录。
# 用法（在 ai_studio/ 目录下）：./tool/build_release_apk.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "→ 确认 demo_config.json 不会被用到"
# 这个脚本故意不读任何 --dart-define；flutter build apk 不带参数就是干净的。
flutter build apk --release

OUT="build/app/outputs/flutter-apk/app-release.apk"
echo "→ 扫描产物里有没有密钥"
if unzip -p "$OUT" 'classes*.dex' | strings -n 8 | grep -qE 'sk-[A-Za-z0-9]{20,}'; then
  echo "✗ 产物里发现疑似密钥，拒绝发布" >&2
  exit 1
fi

mkdir -p ../release
cp "$OUT" ../release/ai_studio.apk
echo "✓ release/ai_studio.apk 已更新（$(du -h ../release/ai_studio.apk | cut -f1)）"
