#!/usr/bin/env bash
# 一键部署脚本（源码 -> 运行目录 /www/wwwroot/ezbookkeeping）
# 用法:
#   bash deploy/ezbk-deploy.sh            # 全部：构建前端 + 快速编译后端 + 重启
#   bash deploy/ezbk-deploy.sh frontend   # 只构建并同步前端（public/ + templates/，无需重启）
#   bash deploy/ezbk-deploy.sh backend    # 只快速编译后端并重启（等同 ezbk-backend-quick.sh）
set -euo pipefail

WHAT="${1:-all}"
SRC="${EZBK_SRC:-/opt/ezbookkeeping-src}"
RUN="${EZBK_RUN:-/www/wwwroot/ezbookkeeping}"

cd "$SRC"

deploy_frontend() {
  [ -d node_modules ] || npm install
  echo "[ezbk] building frontend (npm run build) ... Vite 8 在 3 核 VPS 上约需 8-12 分钟，请耐心等待"
  npm run build
  echo "[ezbk] syncing dist -> $RUN/public (rsync --delete) and templates"
  rsync -a --delete "$SRC/dist/" "$RUN/public/"
  rsync -a "$SRC/templates/" "$RUN/templates/"
  chown -R ezbk:ezbk "$RUN/public" "$RUN/templates"
  echo "[ezbk] frontend deployed (刷新浏览器即可看到新版本；如启用了 PWA/service worker 请强制刷新)"
}

case "$WHAT" in
  frontend) deploy_frontend ;;
  backend)  bash "$SRC/deploy/ezbk-backend-quick.sh" ;;
  all)      deploy_frontend; bash "$SRC/deploy/ezbk-backend-quick.sh" ;;
  *) echo "Usage: $0 [all|frontend|backend]"; exit 2 ;;
esac
