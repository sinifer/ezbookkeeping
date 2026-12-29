#!/usr/bin/env bash
# 快速增量编译后端并部署重启（不走 go build -a，通常几秒~几十秒）
# 用法: bash deploy/ezbk-backend-quick.sh
set -euo pipefail

SRC="${EZBK_SRC:-/opt/ezbookkeeping-src}"
RUN="${EZBK_RUN:-/www/wwwroot/ezbookkeeping}"
SERVICE="${EZBK_SERVICE:-ezbookkeeping}"

cd "$SRC"
VERSION=$(grep '"version": ' package.json | awk -F ':' '{print $2}' | tr -d ' ,"')
HASH=$(git rev-parse --short=7 HEAD)
echo "[ezbk] quick backend build: version=$VERSION commit=$HASH"

CGO_ENABLED=1 go build -trimpath \
  -ldflags "-w -s -X main.Version=$VERSION -X main.CommitHash=$HASH -X main.BuildUnixTime=$(date +%s)" \
  -o ezbookkeeping-dev ezbookkeeping.go

if [ -f "$RUN/ezbookkeeping" ]; then cp -a "$RUN/ezbookkeeping" "$RUN/ezbookkeeping.prev"; fi
install -m 755 ezbookkeeping-dev "$RUN/ezbookkeeping"
chown ezbk:ezbk "$RUN/ezbookkeeping"
systemctl restart "$SERVICE"
sleep 1

if systemctl is-active --quiet "$SERVICE"; then
  code=$(curl -s -o /dev/null -w '%{http_code}' -m 5 http://127.0.0.1:8080/ || true)
  echo "[ezbk] deployed & restarted OK (http $code)"
else
  echo "[ezbk] service failed, auto rollback to previous binary"
  if [ -f "$RUN/ezbookkeeping.prev" ]; then
    cp -a "$RUN/ezbookkeeping.prev" "$RUN/ezbookkeeping"
    systemctl restart "$SERVICE"
  fi
  exit 1
fi
