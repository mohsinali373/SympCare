#!/usr/bin/env bash
# Starts the SympCare API (port 8000) and web app (port 8080), waits for the
# API to answer, opens the browser (skip with SYMPC_NO_BROWSER=1), and stops
# both servers on Ctrl+C.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
API_PORT="${SYMPC_API_PORT:-8000}"
WEB_PORT="${SYMPC_WEB_PORT:-8080}"
STARTUP_SECONDS=90
APP_URL="http://127.0.0.1:$WEB_PORT"
LOG_DIR="$ROOT/.local-cache/logs"

if [ -x "$ROOT/.venv/Scripts/python.exe" ]; then PY="$ROOT/.venv/Scripts/python.exe"
elif [ -x "$ROOT/.venv/bin/python" ]; then PY="$ROOT/.venv/bin/python"
else echo "The Python environment is missing. Run ./setup.sh first." >&2; exit 1
fi
[ -f "$ROOT/mobile/build/web/index.html" ] || { echo "The web build is missing. Run ./setup.sh first." >&2; exit 1; }

port_open() { "$PY" -c "import socket,sys; s=socket.socket(); s.settimeout(1); sys.exit(0 if s.connect_ex(('127.0.0.1', $1))==0 else 1)"; }
open_browser() {
  if command -v cmd.exe >/dev/null 2>&1; then cmd.exe /c start "" "$1" >/dev/null 2>&1
  elif command -v open >/dev/null 2>&1; then open "$1"
  elif command -v xdg-open >/dev/null 2>&1; then xdg-open "$1" >/dev/null 2>&1
  fi
}

mkdir -p "$LOG_DIR"
PIDS=()
cleanup() { [ "${#PIDS[@]}" -gt 0 ] && kill "${PIDS[@]}" 2>/dev/null || true; }
trap cleanup EXIT INT TERM

if port_open "$API_PORT"; then
  echo "API already running on port $API_PORT."
else
  echo "Starting API on http://127.0.0.1:$API_PORT (log: .local-cache/logs/api.log) ..."
  "$PY" -m uvicorn app:app --app-dir "$ROOT/backend" --host 127.0.0.1 --port "$API_PORT" >"$LOG_DIR/api.log" 2>&1 &
  PIDS+=("$!")
fi

for _ in $(seq "$STARTUP_SECONDS"); do
  "$PY" -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:$API_PORT/health', timeout=3)" >/dev/null 2>&1 && break
  sleep 1
done
"$PY" -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:$API_PORT/health', timeout=3)" >/dev/null 2>&1 \
  || { echo "The API did not start. See .local-cache/logs/api.log" >&2; exit 1; }

if port_open "$WEB_PORT"; then
  echo "Web app already running on port $WEB_PORT."
else
  echo "Starting web app on $APP_URL ..."
  "$PY" -m http.server "$WEB_PORT" --bind 127.0.0.1 --directory "$ROOT/mobile/build/web" >"$LOG_DIR/web.log" 2>&1 &
  PIDS+=("$!")
fi

[ "${SYMPC_NO_BROWSER:-0}" = 1 ] || open_browser "$APP_URL"
printf '\n\033[32mSympCare is running: %s  (API docs: http://127.0.0.1:%s/docs)\033[0m\n' "$APP_URL" "$API_PORT"
if [ "${#PIDS[@]}" -gt 0 ]; then
  echo "Press Ctrl+C to stop."
  wait
fi
