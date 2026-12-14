#!/bin/bash
# 英语跃迁站 · 一键推送到 GitHub + 自动版本管理
# 用法：双击运行；会询问本次改动说明，自动升版本号并打 tag

cd "$(dirname "$0")" || exit 1
set -e

REPO_URL="https://github.com/${GITHUB_USER:-REPLACE_ME}/english-station.git"
PY=/Users/lingmeng2008/.workbuddy/binaries/python/versions/3.13.12/bin/python3

echo "🌱 英语跃迁站 · 推送到 GitHub"
echo "=============================="
echo ""

# 读取 token（优先环境变量，其次令牌文件）
TOKEN="${GITHUB_TOKEN:-}"
if [ -z "$TOKEN" ] && [ -f ~/.github_token ]; then
  TOKEN=$(cat ~/.github_token | tr -d '\n')
fi
if [ -z "$TOKEN" ]; then
  echo "✗ 未找到 GitHub token。二选一："
  echo "  1) 把 token 存到文件：echo '你的token' > ~/.github_token && chmod 600 ~/.github_token"
  echo "  2) 或设环境变量：export GITHUB_TOKEN=你的token"
  echo ""
  echo "token 生成地址：https://github.com/settings/tokens （勾 repo 权限）"
  exit 1
fi

if [ "${GITHUB_USER:-REPLACE_ME}" = "REPLACE_ME" ]; then
  echo "✗ 请先设置你的 GitHub 用户名：export GITHUB_USER=你的用户名"
  echo "  或编辑本脚本第 8 行的 GITHUB_USER 默认值"
  exit 1
fi

# 读取当前版本并自增补丁号
CUR=$(cat VERSION.txt | tr -d '\n')
NEW=$($PY -c "
v='$CUR'.lstrip('v')
a=b=c=0
p=v.split('.')
if len(p)>=3: a,b,c=int(p[0]),int(p[1]),int(p[2])
print(f'v{a}.{b}.{c+1}')
")
echo "当前版本: $CUR  →  新版本: $NEW"
echo ""

read -r -p "本次改动说明（直接回车用默认）: " MSG
MSG=${MSG:-"更新英语跃迁站 $NEW"}

# 初始化/配置 git
if [ ! -d .git ]; then
  git init -q
  git remote add origin "https://${TOKEN}@github.com/${GITHUB_USER}/english-station.git"
  echo "✓ 已初始化仓库"
else
  git remote set-url origin "https://${TOKEN}@github.com/${GITHUB_USER}/english-station.git"
fi

git config user.name  "${GIT_NAME:-English Station}"
git config user.email "${GIT_EMAIL:-station@example.com}"

# 版本号写入文件
echo "$NEW" > VERSION.txt

git add -A
git commit -q -m "$NEW - $MSG"
git branch -M main
echo "✓ 已提交: $NEW - $MSG"

# 推送（首次可能需 -u）
if ! git push -q -u origin main 2>/dev/null; then
  echo "首次推送，创建远程仓库..."
  # 用 API 创建仓库（若不存在）
  curl -s -X POST -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" \
    https://api.github.com/user/repos \
    -d '{"name":"english-station","description":"小升初英语学习平台（框架离线版，媒体资源另存）","private":false}' \
    >/dev/null 2>&1
  git push -q -u origin main
fi
echo "✓ 已推送到 GitHub"

# 打版本标签
git tag -a "$NEW" -m "$MSG" 2>/dev/null || git tag -f "$NEW" -m "$MSG"
git push -q --tags 2>/dev/null || true
echo "✓ 已打版本标签: $NEW"

echo ""
echo "🎉 完成！"
echo "仓库地址: https://github.com/${GITHUB_USER}/english-station"
echo "历史版本: git tag 查看；回退用 git checkout <版本号>"
echo ""
echo "⚠️  安全提醒：token 只存在本机 ~/.github_token，不要提交进仓库。"
