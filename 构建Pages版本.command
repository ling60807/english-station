#!/bin/bash
# 生成 GitHub Pages 专用目录（只含框架，不含 5.7G 视频/125M 教材）
# 输出到 ./gh-pages/，推送这个目录到 GitHub 即可得到固定域名
cd "$(dirname "$0")" || exit 1
BASE="$(pwd)"
OUT="$BASE/gh-pages"

echo "🌱 构建 GitHub Pages 版本..."
rm -rf "$OUT"; mkdir -p "$OUT/icons"

# 核心框架文件
for f in index.html data.json sw.js manifest.webmanifest template.html build_data.py serve.py \
         go.html tunnel.txt \
         离线版使用说明.md 零网络启动-Mac.command 零网络启动-Windows.bat \
         启动平台.command 启动平台-公网版.command 公网守护.command qr_gen.swift \
         VERSION.txt .gitignore; do
  [ -f "$BASE/$f" ] && cp "$BASE/$f" "$OUT/$f"
done
cp "$BASE/icons/"*.png "$OUT/icons/" 2>/dev/null

# GitHub Pages 需要一个 .nojekyll（避免 Jekyll 处理）
touch "$OUT/.nojekyll"

# 清掉 AppleDouble
find "$OUT" -name '._*' -delete 2>/dev/null

echo "✓ 已生成: $OUT"
echo "  文件数: $(find "$OUT" -type f | wc -l | tr -d ' ')"
echo "  大小: $(du -sh "$OUT" | cut -f1)"
echo ""
echo "说明：视频/音频/教材【不在】Pages 里（5.7G 太大，Pages 限制1G）。"
echo "      平板上框架+PWA缓存照常用，视频走本地/U盘/预缓存。"
