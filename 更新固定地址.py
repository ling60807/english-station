#!/usr/bin/env python3
# 把当前隧道地址写入 GitHub Pages 的 tunnel.txt，让固定二维码始终跳到最新地址
# 用法: python3 更新固定地址.py "https://xxx.trycloudflare.com/index.html"
import sys, os, json, base64, time, urllib.request

def main():
    if len(sys.argv) < 2:
        print("用法: python3 更新固定地址.py <url>")
        sys.exit(1)
    new_url = sys.argv[1].strip()
    token = ""
    tk = os.path.expanduser("~/.github_token")
    if os.path.exists(tk):
        token = open(tk, encoding="utf-8").read().strip()
    if not token:
        print("缺少 ~/.github_token")
        sys.exit(2)

    repo = "ling60807/english-station"
    path = "tunnel.txt"
    api = f"https://api.github.com/repos/{repo}/contents/{path}"
    headers = {
        "Authorization": f"Bearer {token}",
        "Accept": "application/vnd.github+json",
        "User-Agent": "eng-station-guard"
    }

    # 先读现有 sha
    sha = None
    try:
        req = urllib.request.Request(api, headers=headers)
        data = json.load(urllib.request.urlopen(req, timeout=20))
        sha = data.get("sha")
    except Exception:
        sha = None  # 文件不存在时直接创建

    # 若已是新地址，跳过（避免无谓提交）
    try:
        req = urllib.request.Request(api, headers=headers)
        data = json.load(urllib.request.urlopen(req, timeout=20))
        old = base64.b64decode(data.get("content", "")).decode("utf-8", "ignore").strip()
        if old == new_url:
            print("SKIP: 地址未变化")
            return
    except Exception:
        pass

    payload = {
        "message": f"更新跳转地址 {time.strftime('%Y-%m-%d %H:%M')}",
        "content": base64.b64encode((new_url + "\n").encode("utf-8")).decode("ascii"),
        "branch": "main"
    }
    if sha:
        payload["sha"] = sha

    req = urllib.request.Request(
        api, data=json.dumps(payload).encode("utf-8"), headers=headers, method="PUT")
    resp = json.load(urllib.request.urlopen(req, timeout=20))
    print("OK: Pages 跳转地址已更新 ->", new_url)

if __name__ == "__main__":
    main()
