#!/bin/bash
# Neo Video Director for Mac: first-time setup. Installs the app's own Python, Blender and the app itself into
# ~/Library/Application Support/HomeRender, then starts it. Safe to run again (it skips what is already there).
set -e
export LOCALAPPDATA="$HOME/Library/Application Support"
ROOT="$LOCALAPPDATA/HomeRender"
RES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARCH="$(uname -m)"
[ "$ARCH" = "arm64" ] && PYARCH="aarch64" || PYARCH="x86_64"
[ "$ARCH" = "arm64" ] && BLARCH="arm64" || BLARCH="x64"
step() { printf "\n\033[35m==> %s\033[0m\n" "$1"; }
fail() { printf "\n\033[31m%s\033[0m\n" "$1"; [ -z "$HR_CI" ] && read -n 1 -s -r -p "Press any key to close."; exit 1; }
trap 'fail "Setup stopped because of an error (see above). Check the internet connection and open Neo Video Director again."' ERR

printf "\n  \033[36mNeo Video Director setup\033[0m\n  Animated films rendered free on your own Mac\n  Installing into %s\n" "$ROOT"
mkdir -p "$ROOT"

if [ ! -x "$ROOT/python/bin/python3" ]; then
  step "Getting the app's own Python (about 20 MB). It is separate from any Python you already have"
  URL="$(curl -fsSL https://api.github.com/repos/astral-sh/python-build-standalone/releases/latest \
        | grep -Eo "https://[^\"]*cpython-3\.13\.[0-9]+(\+|%2B)[0-9]+-${PYARCH}-apple-darwin-install_only\.tar\.gz" | head -1)"
  [ -n "$URL" ] || URL="https://github.com/astral-sh/python-build-standalone/releases/download/20241206/cpython-3.13.1%2B20241206-${PYARCH}-apple-darwin-install_only.tar.gz"
  curl -fL --progress-bar "$URL" -o "$ROOT/python.tar.gz"
  tar -xzf "$ROOT/python.tar.gz" -C "$ROOT" && rm -f "$ROOT/python.tar.gz"
else
  step "The app's own Python is already here"
fi

step "Getting Neo Video Director"
"$ROOT/python/bin/python3" "$RES/bootstrap.py" "$ROOT" || fail "Could not download the app."

BL=""
for c in "/Applications/Blender.app" "$HOME/Applications/Blender.app" "$ROOT/blender/Blender.app"; do
  [ -x "$c/Contents/MacOS/Blender" ] && BL="$c" && break
done
if [ -z "$BL" ]; then
  step "Getting Blender (about 400 MB, this can take several minutes)"
  for V in 5.3.0 5.2.0 4.5.0; do
    MAJ="${V%.*}"
    if curl -fL --progress-bar "https://download.blender.org/release/Blender${MAJ}/blender-${V}-macos-${BLARCH}.dmg" -o "$ROOT/blender.dmg"; then
      break
    fi
  done
  [ -s "$ROOT/blender.dmg" ] || fail "Blender could not be downloaded. Install it from https://www.blender.org/download/ and open Neo Video Director again."
  MNT="$(mktemp -d)"
  hdiutil attach -nobrowse -quiet -mountpoint "$MNT" "$ROOT/blender.dmg"
  mkdir -p "$ROOT/blender"
  cp -R "$MNT/Blender.app" "$ROOT/blender/"
  hdiutil detach -quiet "$MNT" || true
  rm -f "$ROOT/blender.dmg"
  xattr -dr com.apple.quarantine "$ROOT/blender/Blender.app" 2>/dev/null || true
  BL="$ROOT/blender/Blender.app"
else
  step "Blender is already installed"
fi
echo "    Blender: $BL"

date > "$ROOT/.installed"
step "Done! Starting Neo Video Director..."
echo "    Next time, just open Neo Video Director from Applications. It updates itself."
[ -n "$HR_CI" ] && exit 0
cd "$ROOT/app/agent" && nohup "$ROOT/python/bin/python3" "$ROOT/app/agent/homerender.py" --app >/dev/null 2>&1 &
sleep 4
osascript -e 'tell application "Terminal" to close (every window whose name contains "install.command")' >/dev/null 2>&1 &
exit 0
