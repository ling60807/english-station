#!/bin/bash
# 英语跃迁站 · 公网守护（断线自动重连 + 二维码自动更新）
# 双击运行，保持窗口打开即可；关闭窗口=停止守护。
# 它会：① 保证本地服务在跑 ② 保证公网隧道在跑 ③ 域名/IP 一变就自动重画二维码。

cd "$(dirname "$0")" || exit 1
BASE="$(pwd)"
PY=/Users/lingmeng2008/.workbuddy/binaries/python/versions/3.13.12/bin/python3
CF=/Users/lingmeng2008/.local/bin/cloudflared
TLOG="$BASE/.tunnel.log"
QRGEN="$BASE/qr_gen.swift"
QR_PUBLIC="$BASE/扫码访问-公网.png"
QR_LAN="$BASE/扫码访问-局域网.png"
STATE="$BASE/.guard_state"
URL_FILE="$BASE/当前公网地址.txt"

mkdir -p "$BASE"
echo "🌱 英语跃迁站 · 公网守护"
echo "================================"
echo "保持此窗口打开；关掉窗口就停止守护。"
echo ""

# ---------- 1. 确保本地服务 8123 在跑 ----------
ensure_local(){
  if ! curl -s --max-time 2 -o /dev/null http://127.0.0.1:8123/index.html; then
    "$PY" serve.py 8123 >/dev/null 2>&1 &
    echo "✓ 本地服务已启动 (8123)"
  fi
}

# ---------- 2. 重新生成局域网二维码（IP 变化时） ----------
refresh_lan_qr(){
  local IP
  IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null)
  [ -z "$IP" ] && return
  swift "$QRGEN" "http://$IP:8123/index.html" "$QR_LAN" >/dev/null 2>&1
  echo "$IP" > "$STATE.lan_ip"
  echo "  局域网二维码已更新 → http://$IP:8123/index.html"
}

# ---------- 3. 从日志里取当前隧道域名 ----------
get_tunnel_url(){
  grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$TLOG" 2>/dev/null \
    | grep -v '^https://api\.' | sort -u | head -1
}

# ---------- 4. 检查隧道是否真的可用（必须 HTTP 200，避免 530 错误页误判） ----------
tunnel_ok(){
  local u="$1" code
  [ -z "$u" ] && return 1
  code=$(curl -s --max-time 10 -o /dev/null -w "%{http_code}" "$u/index.html")
  [ "$code" = "200" ]
}

# ---------- 5. 重建隧道 ----------
rebuild_tunnel(){
  echo "⚠ 公网断开，正在重建隧道…"
  pkill -x cloudflared 2>/dev/null
  : > "$TLOG"
  "$CF" tunnel --url http://localhost:8123 --protocol http2 --no-autoupdate > "$TLOG" 2>&1 &
  echo "down" > "$STATE.net"          # 标记：当前处于断线状态
  echo "$(date +%s)" > "$STATE.lasttry"
}

# ---------- 6. 系统通知 ----------
notify(){
  local title="$1" msg="$2"
  osascript -e "display notification \"$msg\" with title \"$title\" sound name \"Ping\"" >/dev/null 2>&1
}

ensure_local
rm -f "$STATE.phase"

echo "开始守护（每 20 秒检查一次）…"
echo "公网恢复时会自动弹系统通知。"
echo ""

while true; do
  # 局域网 IP 变化检测
  IP_NOW=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null)
  IP_OLD=$(cat "$STATE.lan_ip" 2>/dev/null)
  if [ -n "$IP_NOW" ] && [ "$IP_NOW" != "$IP_OLD" ]; then
    echo "🔄 检测到局域网 IP 变化：$IP_OLD → $IP_NOW"
    refresh_lan_qr
    notify "英语跃迁站" "局域网地址已更新：$IP_NOW"
  fi

  URL=$(get_tunnel_url)

  if tunnel_ok "$URL"; then
    OLD_URL=$(cat "$STATE.url" 2>/dev/null)
    WAS_DOWN=$(cat "$STATE.net" 2>/dev/null)
    if [ "$URL" != "$OLD_URL" ]; then
      echo "$URL" > "$STATE.url"
      echo "$URL/index.html" > "$URL_FILE"
      swift "$QRGEN" "$URL/index.html" "$QR_PUBLIC" >/dev/null 2>&1
      # 更新固定入口（GitHub Pages 跳转页），让固定二维码始终跳到新地址
      "$PY" "$BASE/更新固定地址.py" "$URL/index.html" >/dev/null 2>&1
      echo "✅ 公网已就绪：$URL/index.html"
      echo "   公网二维码 + 固定入口已自动更新"
      rm -f "$STATE.phase"
      # 只有"曾断线"或"域名变化"才通知，避免首次启动误报
      if [ "$WAS_DOWN" = "down" ] || [ -n "$OLD_URL" ]; then
        notify "英语跃迁站·公网已恢复" "固定二维码无需更换，直接刷新页面即可"
      fi
    fi
    echo "up" > "$STATE.net"
  else
    # 断线时：每 60 秒才重建一次，避免 Cloudflare 故障期间疯狂重试
    LAST=$(cat "$STATE.lasttry" 2>/dev/null); LAST=${LAST:-0}
    NOW=$(date +%s)
    if [ $((NOW - LAST)) -ge 60 ]; then
      rebuild_tunnel
    fi
  fi

  sleep 20
done
