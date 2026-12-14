#!/bin/bash
# Hand Control - one-command installer for Mac (Intel + Apple Silicon) and Linux
# Usage (paste in Terminal):
#   curl -fsSL https://raw.githubusercontent.com/A-Shoukry/hand-control/main/install.sh | bash
set -e

REPO_ZIP="https://github.com/A-Shoukry/hand-control/archive/refs/heads/main.zip"
PY_VER="3.12.10"
PY_PKG="https://www.python.org/ftp/python/${PY_VER}/python-${PY_VER}-macos11.pkg"
APP_DIR="$HOME/HandControl"
DESKTOP="$HOME/Desktop"

say() { printf "\n\033[1;32m==> %s\033[0m\n" "$1"; }
fail() { printf "\n\033[1;31mError: %s\033[0m\n" "$1"; exit 1; }

OS="$(uname)"
case "$OS" in Darwin|Linux) ;; *) fail "Use install.ps1 on Windows.";; esac
if [ "$OS" = "Linux" ]; then
  DESKTOP="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
  [ "$(uname -m)" = "x86_64" ] || fail "On Linux only 64-bit Intel/AMD PCs are supported."
fi

# 1) Find a Python that MediaPipe supports (3.9 - 3.12)
find_python() {
  for v in 3.12 3.11 3.10; do
    for p in "/Library/Frameworks/Python.framework/Versions/$v/bin/python$v" \
             "/opt/homebrew/bin/python$v" "/usr/local/bin/python$v" "$(command -v python$v 2>/dev/null)"; do
      if [ -n "$p" ] && [ -x "$p" ]; then echo "$p"; return 0; fi
    done
  done
  p="$(command -v python3 2>/dev/null)"
  if [ -n "$p" ] && "$p" -c 'import sys; sys.exit(not (3,9) <= sys.version_info[:2] <= (3,12))'; then echo "$p"; return 0; fi
  return 1
}

PY="$(find_python || true)"
if [ -z "$PY" ] && [ "$OS" = "Linux" ]; then
  fail "Python 3.9 - 3.12 is needed. On Ubuntu/Debian run:  sudo apt install python3 python3-venv   (Ubuntu 24.04 or 22.04 works)"
fi
if [ -z "$PY" ]; then
  say "Installing Python ${PY_VER} from python.org (you'll be asked for your Mac password)"
  TMP_PKG="$(mktemp -d)/python.pkg"
  curl -fL --progress-bar "$PY_PKG" -o "$TMP_PKG" || fail "Could not download Python."
  sudo installer -pkg "$TMP_PKG" -target / || fail "Python install failed."
  PY="/Library/Frameworks/Python.framework/Versions/3.12/bin/python3.12"
  [ -x "$PY" ] || fail "Python was installed but not found at $PY"
fi
say "Using Python: $PY ($("$PY" -c 'import platform;print(platform.machine())'))"

# 2) Get the app files
mkdir -p "$APP_DIR"
SRC_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
if [ -n "$SRC_DIR" ] && [ -f "$SRC_DIR/hand_control.py" ]; then
  say "Copying app files to $APP_DIR"
  [ "$SRC_DIR" = "$APP_DIR" ] || cp "$SRC_DIR/hand_control.py" "$SRC_DIR/requirements.txt" "$APP_DIR/"
else
  say "Downloading Hand Control"
  TMP="$(mktemp -d)"
  curl -fsSL "$REPO_ZIP" -o "$TMP/app.zip" || fail "Could not download the app."
  unzip -q "$TMP/app.zip" -d "$TMP"
  cp "$TMP"/hand-control-main/hand_control.py "$TMP"/hand-control-main/requirements.txt "$APP_DIR/"
  rm -rf "$TMP"
fi

# 3) Private Python environment + libraries
say "Installing libraries (MediaPipe, OpenCV...). This takes a few minutes the first time."
"$PY" -m venv "$APP_DIR/venv" || fail "Could not create the Python environment. On Ubuntu/Debian run: sudo apt install python3-venv"
"$APP_DIR/venv/bin/python" -m pip install --quiet --upgrade pip
"$APP_DIR/venv/bin/python" -m pip install --quiet -r "$APP_DIR/requirements.txt" || fail "Library install failed."

# 4) Download the hand model now so the first start is fast
say "Downloading the hand model (~8 MB, one time)"
"$APP_DIR/venv/bin/python" -c "import sys; sys.path.insert(0, '$APP_DIR'); import hand_control as h; h.ensure_model()"

# 5) Desktop start / stop icons
if [ "$OS" = "Linux" ]; then
  mkdir -p "$DESKTOP" "$HOME/.local/share/applications"
  for f in "$DESKTOP" "$HOME/.local/share/applications"; do
    cat > "$f/hand-control.desktop" <<DSK
[Desktop Entry]
Type=Application
Name=Hand Control
Exec=$APP_DIR/venv/bin/python $APP_DIR/hand_control.py
Path=$APP_DIR
Icon=camera-web
Terminal=false
DSK
    cat > "$f/stop-hand-control.desktop" <<DSK
[Desktop Entry]
Type=Application
Name=Stop Hand Control
Exec=pkill -f HandControl/hand_control.py
Icon=process-stop
Terminal=false
DSK
    chmod +x "$f/hand-control.desktop" "$f/stop-hand-control.desktop"
    command -v gio >/dev/null && gio set "$f/hand-control.desktop" metadata::trusted true 2>/dev/null || true
    command -v gio >/dev/null && gio set "$f/stop-hand-control.desktop" metadata::trusted true 2>/dev/null || true
  done
  say "Done! Find \"Hand Control\" and \"Stop Hand Control\" in your apps menu (and on the Desktop)."
  cat <<'MSG'

Notes for Linux:
  - Key presses need an X11 session. On Wayland (Ubuntu default), pick "Ubuntu on Xorg"
    on the login screen (gear icon) if gestures show but nothing happens.
  - On the Desktop, right-click the icon > "Allow Launching" the first time.
Stop: press Q in the camera window, or open "Stop Hand Control".
MSG
  exit 0
fi

cat > "$DESKTOP/Hand Control.command" <<CMD
#!/bin/bash
cd "$APP_DIR" && exec "$APP_DIR/venv/bin/python" "$APP_DIR/hand_control.py" "\$@"
CMD
cat > "$DESKTOP/Stop Hand Control.command" <<'CMD'
#!/bin/bash
pkill -f "HandControl/hand_control.py" && echo "Hand Control stopped." || echo "Hand Control was not running."
sleep 1
osascript -e 'tell application "Terminal" to close (every window whose name contains "Stop Hand Control")' >/dev/null 2>&1 &
CMD
chmod +x "$DESKTOP/Hand Control.command" "$DESKTOP/Stop Hand Control.command"
xattr -d com.apple.quarantine "$DESKTOP/Hand Control.command" "$DESKTOP/Stop Hand Control.command" 2>/dev/null || true

say "Done! Two icons are on your Desktop: \"Hand Control\" and \"Stop Hand Control\"."
cat <<'MSG'

One-time permissions (macOS will ask on first start):
  1. Camera:        click "Allow" when asked for Terminal.
  2. Accessibility: System Settings > Privacy & Security > Accessibility > turn ON "Terminal".
     (Needed so the app can press Space / arrow keys. Restart Hand Control after turning it on.)

Start: double-click "Hand Control" on your Desktop.
Stop:  press Q in the camera window, or double-click "Stop Hand Control".
MSG
