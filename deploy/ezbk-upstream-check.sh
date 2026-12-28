#!/usr/bin/env bash
# 上游版本检查（只 fetch + 显示，不切换/不修改任何分支）
# 用法: bash deploy/ezbk-upstream-check.sh
set -euo pipefail

SRC="${EZBK_SRC:-/opt/ezbookkeeping-src}"
cd "$SRC"

echo "[ezbk] fetching upstream tags/branches..."
git fetch upstream --tags --prune 2>&1 | tail -2 || true

BASE=$(git merge-base HEAD upstream/main 2>/dev/null || true)
echo
echo "===== ezBookkeeping 版本检查 ====="
echo "当前分支      : $(git rev-parse --abbrev-ref HEAD) @ $(git rev-parse --short HEAD) ($(git log -1 --pretty=%s))"
echo "当前分支基线  : $(git describe --tags --abbrev=0 "$BASE" 2>/dev/null || echo "$BASE")"
echo "上游 main     : $(git rev-parse --short upstream/main 2>/dev/null || echo '(未获取)')"
echo "上游最新 tag  : $(git tag --list 'v*' --sort=-v:refname | head -1)"
echo
echo "----- 本地 custom 提交（相对上游基线） -----"
git log --oneline "${BASE}..HEAD" 2>/dev/null | head -30 || true
echo
echo "----- 最近 6 个上游 tag -----"
git tag --list 'v*' --sort=-v:refname | head -6
echo
echo "如需升级，请按 deploy/UPGRADE_CHECKLIST.md 操作。"
