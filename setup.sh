#!/usr/bin/env bash
# One-command SympCare setup for Git Bash (Windows), Linux and macOS.
# Creates the Python environment, installs dependencies, prepares the
# database, downloads Flutter only when the web build is missing, builds
# the web app, then starts everything with ./run.sh.
#
#   ./setup.sh            set up and run
#   ./setup.sh --rebuild  rebuild the web app even if a build exists
#   ./setup.sh --no-run   set up without starting the servers
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MIN_PY_MAJOR=3
MIN_PY_MINOR=11
FLUTTER_HOME="${SYMPC_FLUTTER_HOME:-$HOME/.sympcare/flutter}"
REBUILD=0
RUN=1

for arg in "$@"; do
  case "$arg" in
    --rebuild) REBUILD=1 ;;
    --no-run) RUN=0 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

step() { printf '\n\033[36m==> %s\033[0m\n' "$1"; }
fail() { printf '\n\033[31mSetup stopped: %s\033[0m\n' "$1" >&2; exit 1; }

venv_python() {
  if [ -x "$ROOT/.venv/Scripts/python.exe" ]; then echo "$ROOT/.venv/Scripts/python.exe"
  elif [ -x "$ROOT/.venv/bin/python" ]; then echo "$ROOT/.venv/bin/python"
  fi
}

python_ok() {
  "$@" -c "import sys; sys.exit(0 if sys.version_info >= ($MIN_PY_MAJOR, $MIN_PY_MINOR) else 1)" >/dev/null 2>&1
}

find_python() {
  local candidate
  for candidate in "py -3" python3 python; do
    # shellcheck disable=SC2086
    if command -v ${candidate%% *} >/dev/null 2>&1 && python_ok $candidate; then
      echo "$candidate"; return 0
    fi
  done
  return 1
}

find_flutter() {
  if command -v flutter >/dev/null 2>&1; then command -v flutter; return 0; fi
  local dir
  for dir in "$FLUTTER_HOME" "/c/tools/flutter" "$HOME/flutter"; do
    if [ -x "$dir/bin/flutter" ]; then echo "$dir/bin/flutter"; return 0; fi
  done
  return 1
}

printf '\033[32mSympCare setup\033[0m\nProject folder: %s\n' "$ROOT"

step "Checking the Python environment (.venv)"
PY="$(venv_python || true)"
if [ -n "$PY" ] && python_ok "$PY"; then
  echo "Existing environment: $PY"
else
  SYSTEM_PY="$(find_python)" || fail "Python $MIN_PY_MAJOR.$MIN_PY_MINOR+ is required. Install it from https://www.python.org/downloads/ and run ./setup.sh again."
  echo "Creating .venv with: $SYSTEM_PY"
  # shellcheck disable=SC2086
  $SYSTEM_PY -m venv "$ROOT/.venv" || fail "Could not create the virtual environment."
  PY="$(venv_python)"
fi
"$PY" -m pip install --upgrade pip --quiet || fail "pip upgrade failed."

step "Installing backend, ML and explainability dependencies"
"$PY" -m pip install --quiet -r "$ROOT/backend/requirements.txt" -r "$ROOT/ml/requirements-lime.txt" \
  || fail "Dependency installation failed."

step "Preparing the SQLite database"
"$PY" "$ROOT/backend/manage.py" init || fail "Database setup failed."

step "Preparing the Flutter app"
if [ "$REBUILD" = 1 ] || [ ! -f "$ROOT/mobile/build/web/index.html" ]; then
  FLUTTER="$(find_flutter || true)"
  if [ -z "$FLUTTER" ]; then
    command -v git >/dev/null 2>&1 || fail "Git is required to download Flutter. Install Git and run ./setup.sh again."
    echo "Downloading Flutter stable into $FLUTTER_HOME (about 1.5 GB including tools)..."
    mkdir -p "$(dirname "$FLUTTER_HOME")"
    git clone --depth 1 -b stable https://github.com/flutter/flutter.git "$FLUTTER_HOME" \
      || fail "Flutter download failed. Check your internet connection."
    FLUTTER="$FLUTTER_HOME/bin/flutter"
  fi
  export FLUTTER_SUPPRESS_ANALYTICS=true
  (cd "$ROOT/mobile" && "$FLUTTER" pub get && "$FLUTTER" build web --release) || fail "Flutter web build failed."
else
  echo "Web build already present (run ./setup.sh --rebuild to rebuild it)."
fi

printf '\n\033[32mSetup complete.\033[0m\n'
if [ "$RUN" = 1 ]; then exec "$ROOT/run.sh"; fi
