#!/usr/bin/env bash
# 在运行机 193.22.152.20 上，从构建机 198.2.219.56 拉取构建产物并部署
# 用法: bash /root/ezbk-deploy-from-56.sh [all|frontend|backend]
# 依赖: /root/.ssh/config 中已配置 Host ezbk-build -> root@198.2.219.56
set -euo pipefail

MODE="${1:-all}"
BUILD_HOST="${EZBK_BUILD_HOST:-ezbk-build}"
RUN=/www/wwwroot/ezbookkeeping
SERVICE=ezbookkeeping
TMP=/tmp/ezbk_artifacts

mkdir -p "$TMP"

if [ "$MODE" = "frontend" ] || [ "$MODE" = "all" ]; then
  echo "[deploy-20] fetching frontend artifact from $BUILD_HOST ..."
  scp -q "$BUILD_HOST:/opt/ezbookkeeping-builds/frontend-dist.tar.gz" "$TMP/frontend-dist.tar.gz"
  rm -rf "$TMP/dist" && mkdir -p "$TMP/dist"
  tar xzf "$TMP/frontend-dist.tar.gz" -C "$TMP/dist"
  rsync -a --delete "$TMP/dist/" "$RUN/public/"
  chown -R ezbk:ezbk "$RUN/public"
  echo "[deploy-20] frontend deployed"
fi

if [ "$MODE" = "backend" ] || [ "$MODE" = "all" ]; then
  echo "[deploy-20] fetching backend artifact from $BUILD_HOST ..."
  scp -q "$BUILD_HOST:/opt/ezbookkeeping-builds/ezbookkeeping" "$TMP/ezbookkeeping.new"
  if [ -f "$RUN/ezbookkeeping" ]; then cp -a "$RUN/ezbookkeeping" "$RUN/ezbookkeeping.prev"; fi
  install -m 755 "$TMP/ezbookkeeping.new" "$RUN/ezbookkeeping"
  chown ezbk:ezbk "$RUN/ezbookkeeping"
  systemctl restart "$SERVICE"
  sleep 1
  if systemctl is-active --quiet "$SERVICE"; then
    echo "[deploy-20] backend deployed & restarted OK"
  else
    echo "[deploy-20] service failed, auto rollback"
    if [ -f "$RUN/ezbookkeeping.prev" ]; then
      cp -a "$RUN/ezbookkeeping.prev" "$RUN/ezbookkeeping"
      systemctl restart "$SERVICE"
    fi
    exit 1
  fi
fi

code=$(curl -s -o /dev/null -w '%{http_code}' -m 5 http://127.0.0.1:8080/ || true)
echo "[deploy-20] health check http://127.0.0.1:8080/ -> $code"
if [ "$MODE" = "backend" ] || [ "$MODE" = "all" ]; then
  scp -q "$BUILD_HOST:/opt/ezbookkeeping-builds/BUILD_INFO.txt" "$TMP/BUILD_INFO.txt" || true
  [ -f "$TMP/BUILD_INFO.txt" ] && echo "--- build info ---" && cat "$TMP/BUILD_INFO.txt"
fi
