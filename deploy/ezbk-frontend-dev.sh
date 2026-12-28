#!/usr/bin/env bash
# 前端热更新开发服务器（Vite dev server: 0.0.0.0:8081，API 代理到后端 127.0.0.1:8080）
# 用法: bash deploy/ezbk-frontend-dev.sh start|stop|restart|status|log
set -euo pipefail

SRC="${EZBK_SRC:-/opt/ezbookkeeping-src}"
PIDFILE=/run/ezbk-vite.pid
LOGFILE=/var/log/ezbk-vite-dev.log
cd "$SRC"

running() { [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; }

case "${1:-status}" in
  start)
    if running; then echo "vite dev already running pid=$(cat "$PIDFILE")"; exit 0; fi
    [ -d node_modules ] || npm install
    setsid nohup npm run serve > "$LOGFILE" 2>&1 < /dev/null &
    echo $! > "$PIDFILE"
    sleep 5
    if curl -s -o /dev/null -m 5 http://127.0.0.1:8081/; then
      echo "vite dev started: http://0.0.0.0:8081 (log: $LOGFILE)"
    else
      echo "vite dev may still be starting; check $LOGFILE"; tail -8 "$LOGFILE"
    fi
    ;;
  stop)
    if running; then kill -- -"$(cat "$PIDFILE")" 2>/dev/null || kill "$(cat "$PIDFILE")" 2>/dev/null || true; fi
    pkill -f "$SRC/node_modules/.bin/vite" 2>/dev/null || true
    rm -f "$PIDFILE"
    echo "vite dev stopped"
    ;;
  restart)
    "$0" stop; sleep 1; "$0" start
    ;;
  status)
    if running; then echo "running pid=$(cat "$PIDFILE")"; else echo "not running"; fi
    curl -s -o /dev/null -w "http 8081: %{http_code}\n" -m 3 http://127.0.0.1:8081/ || true
    ;;
  log)
    tail -30 "$LOGFILE"
    ;;
  *)
    echo "Usage: $0 start|stop|restart|status|log"; exit 2
    ;;
esac
