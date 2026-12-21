#!/bin/bash
cd "$(dirname "$0")"

echo "🌱 英语跃迁站启动（局域网 + 公网 双通道）"
echo ""

# 1. 启动本地服务器（若 8123 未占用）
if ! lsof -nP -iTCP:8123 -sTCP:LISTEN >/dev/null 2>&1; then
  /Users/lingmeng2008/.workbuddy/binaries/python/versions/3.13.12/bin/python3 serve.py 8123 >/dev/null 2>&1 &
  echo "✓ 本地服务已启动 (端口 8123)"
else
  echo "✓ 本地服务已在运行 (端口 8123)"
fi

IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null)
echo "  同一Wi-Fi访问: http://$IP:8123/index.html"
echo ""

# 2. 公网穿透健康检查（进程在但连接已断时自动重建）
URL_NOW=$(grep -o 'https://[a-z0-9-]*\.trycloudflare\.com' /tmp/eng-platform-tunnel.log 2>/dev/null | head -1)
if [ -z "$URL_NOW" ] || ! curl -s --max-time 8 -o /dev/null "$URL_NOW/index.html"; then
  pkill -x cloudflared 2>/dev/null
  : > /tmp/eng-platform-tunnel.log
  echo "正在建立公网通道，请稍候 12 秒..."
  /Users/lingmeng2008/.local/bin/cloudflared tunnel --url http://localhost:8123 --protocol http2 --no-autoupdate > /tmp/eng-platform-tunnel.log 2>&1 &
  sleep 12
fi

URL=$(grep -o 'https://[a-z0-9-]*\.trycloudflare\.com' /tmp/eng-platform-tunnel.log 2>/dev/null | head -1)
if [ -n "$URL" ]; then
  echo "✓ 公网地址（蜂窝/微信可用）:"
  echo "  $URL/index.html"
  echo ""
  echo "⚠️  这是临时域名，每次重启会变。用下面的命令随时查看当前地址:"
  echo "  grep -o 'https://[a-z0-9-]*\\.trycloudflare\\.com' /tmp/eng-platform-tunnel.log | head -1"
else
  echo "✗ 公网通道未建立，请检查网络后重跑本脚本"
fi
echo ""
echo "保持此窗口打开；关闭窗口不影响后台服务，但要停止服务需运行:"
echo "  pkill -f 'serve.py 8123'; pkill -x cloudflared"
echo ""
