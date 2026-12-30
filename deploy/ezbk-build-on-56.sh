#!/usr/bin/env bash
# 在构建机 198.2.219.56 上构建 ezBookkeeping 产物，供 193.22.152.20 拉取部署
# 用法: bash deploy/ezbk-build-on-56.sh [all|frontend|backend]
# 产物: /opt/ezbookkeeping-builds/frontend-dist.tar.gz
#       /opt/ezbookkeeping-builds/ezbookkeeping
#       /opt/ezbookkeeping-builds/BUILD_INFO.txt
set -euo pipefail

SRC="${EZBK_SRC:-/opt/ezbookkeeping-src}"
OUT="${EZBK_OUT:-/opt/ezbookkeeping-builds}"
MODE="${1:-all}"

cd "$SRC"
mkdir -p "$OUT"

if [ "$MODE" = "frontend" ] || [ "$MODE" = "all" ]; then
  [ -d node_modules ] || npm install
  echo "[build-56] building frontend (npm run build)..."
  NODE_OPTIONS=--max-old-space-size=4096 npm run build
  tar czf "$OUT/frontend-dist.tar.gz" -C dist .
  echo "[build-56] frontend artifact: $OUT/frontend-dist.tar.gz"
fi

if [ "$MODE" = "backend" ] || [ "$MODE" = "all" ]; then
  VERSION=$(grep '"version": ' package.json | awk -F ':' '{print $2}' | tr -d ' ,"')
  HASH=$(git rev-parse --short=7 HEAD)
  echo "[build-56] building backend: version=$VERSION commit=$HASH"
  CGO_ENABLED=1 go build -trimpath \
    -ldflags "-w -s -X main.Version=$VERSION -X main.CommitHash=$HASH -X main.BuildUnixTime=$(date +%s)" \
    -o ezbookkeeping ezbookkeeping.go
  install -m 755 ezbookkeeping "$OUT/ezbookkeeping"
  echo "[build-56] backend artifact: $OUT/ezbookkeeping"
fi

{
  echo "branch=$(git rev-parse --abbrev-ref HEAD)"
  echo "commit=$(git rev-parse --short=7 HEAD)"
  echo "dirty=$(git status --porcelain | wc -l)"
  echo "built_at=$(date '+%F %T %Z')"
  echo "node=$(node -v) go=$(go version | awk '{print $3}')"
} | tee "$OUT/BUILD_INFO.txt"
