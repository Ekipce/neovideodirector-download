#!/bin/bash
# Neo Video Director for Mac: starts the app, or the installer the first time.
RES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export LOCALAPPDATA="$HOME/Library/Application Support"
ROOT="$LOCALAPPDATA/HomeRender"
PY="$ROOT/python/bin/python3"
AGENT="$ROOT/app/agent/homerender.py"
if [ ! -x "$PY" ] || [ ! -f "$AGENT" ] || [ ! -f "$ROOT/.installed" ]; then
  open -a Terminal "$RES/install.command"
  exit 0
fi
cd "$ROOT/app/agent" && exec "$PY" "$AGENT" --app
