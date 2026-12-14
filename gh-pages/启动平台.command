#!/bin/bash
cd "$(dirname "$0")" || exit 1

echo "🌱 英语跃迁站 · 零网络随身版"
echo "=============================="
echo ""

# 自动寻找任意可用的 python3（不写死某台电脑的路径）
PY=""
for c in python3 /usr/bin/python3 /opt/homebrew/bin/python3 /usr/local/bin/python3; do
  if command -v "$c" >/dev/null 2>&1; then PY=$(command -v "$c"); break; fi
done
if [ -z "$PY" ]; then
  echo "✗ 未找到 python3。"
  echo "  请先安装 Python 3：https://www.python.org/downloads/"
  echo "  装完重新双击本文件即可。"
  echo ""
  read -r -p "按回车退出... " _
  exit 1
fi

PORT=8123
while lsof -nP -iTCP:$PORT -sTCP:LISTEN >/dev/null 2>&1; do PORT=$((PORT+1)); done

IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "127.0.0.1")

echo "✓ 本机打开：            http://localhost:$PORT/index.html"
echo "✓ 手机/平板（同一Wi-Fi）：http://$IP:$PORT/index.html"
echo ""
echo "※ 完全不需要外网；手机需连这台电脑所在的同一 Wi-Fi。"
echo "※ 保持此窗口打开；关闭窗口即停止服务。"
echo ""

"$PY" serve.py "$PORT" >/dev/null 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT
sleep 1
open "http://localhost:$PORT/index.html" 2>/dev/null || true
wait $SRV
