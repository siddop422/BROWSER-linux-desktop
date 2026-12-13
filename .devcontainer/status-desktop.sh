#!/usr/bin/env bash
set -u
uid="$(id -u)"
PORT="${NOVNC_PORT:-6080}"
STATE_DIR="$HOME/.local/state/codespace-desktop"
CONFIG_DIR="$HOME/.config/codespace-desktop"

check_process() {
  if pgrep -u "$uid" -x "$1" >/dev/null 2>&1; then printf 'RUNNING  %s\n' "$1"; else printf 'STOPPED  %s\n' "$1"; fi
}
check_process Xvfb
check_process xfce4-session
check_process x11vnc
if pgrep -u "$uid" -f '[w]ebsockify.*6080' >/dev/null 2>&1; then echo 'RUNNING  websockify (port 6080)'; else echo 'STOPPED  websockify (port 6080)'; fi
if command -v curl >/dev/null 2>&1 && curl --connect-timeout 2 -fsS "http://127.0.0.1:${PORT}/vnc.html" >/dev/null 2>&1; then
  echo "HTTP OK  http://localhost:${PORT}/vnc.html"
else
  echo "HTTP FAIL noVNC is not responding on port ${PORT}"
fi
if [[ -s "$CONFIG_DIR/vnc.pass" ]]; then echo "VNC password: saved at $CONFIG_DIR/vnc.pass (not printed)"; else echo 'VNC password: not created'; fi
printf 'Logs: %s/logs/\n' "$STATE_DIR"