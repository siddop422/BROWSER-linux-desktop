#!/usr/bin/env bash
set -Eeuo pipefail

CONFIG_DIR="$HOME/.config/codespace-desktop"
PASS_FILE="$CONFIG_DIR/vnc.pass"
AUTH_FILE="$CONFIG_DIR/vnc.passwd"
VNC_PORT="${VNC_PORT:-5900}"
mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"
umask 077

for cmd in openssl x11vnc python3; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Missing required command: $cmd" >&2; exit 1; }
done

password="$(openssl rand -hex 4)"
printf '%s' "$password" > "$PASS_FILE"
chmod 600 "$PASS_FILE"
x11vnc -storepasswd "$password" "$AUTH_FILE" >/dev/null
chmod 600 "$AUTH_FILE"

# Stop the old server and wait until its port is actually released before starting a new one.
uid="$(id -u)"
pkill -TERM -u "$uid" -x x11vnc 2>/dev/null || true
released=0
for _ in $(seq 1 15); do
  if ! pgrep -u "$uid" -x x11vnc >/dev/null 2>&1; then
    released=1
    break
  fi
  sleep 1
done
if [[ "$released" -ne 1 ]]; then
  pkill -KILL -u "$uid" -x x11vnc 2>/dev/null || true
  sleep 1
fi

echo "Old VNC server stopped. Starting it with the newly generated password..."
bash .devcontainer/start-desktop.sh
echo
echo "NEW VNC PASSWORD (enter exactly these 8 characters in noVNC):"
printf '%s\n' "$password"
