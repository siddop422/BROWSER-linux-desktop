#!/usr/bin/env bash
set -Eeuo pipefail

DISPLAY_NUMBER="${DISPLAY:-:0}"
RESOLUTION="${DESKTOP_RESOLUTION:-1366x768}"
DEPTH="${DESKTOP_DEPTH:-24}"
NOVNC_PORT="${NOVNC_PORT:-6080}"
VNC_PORT="${VNC_PORT:-5900}"
STATE_DIR="$HOME/.local/state/codespace-desktop"
CONFIG_DIR="$HOME/.config/codespace-desktop"
LOG_DIR="$STATE_DIR/logs"
PASS_FILE="$CONFIG_DIR/vnc.pass"
AUTH_FILE="$CONFIG_DIR/vnc.passwd"
mkdir -p "$LOG_DIR" "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"
umask 077

log() { printf '[desktop] %s\n' "$*"; }
fail() {
  printf '\nERROR: %s\nLogs: %s\n' "$1" "$LOG_DIR" >&2
  exit 1
}

for cmd in Xvfb xdpyinfo dbus-launch startxfce4 x11vnc websockify openssl curl pgrep; do
  command -v "$cmd" >/dev/null 2>&1 || fail "Required command '$cmd' is missing. Rebuild the Codespace container."
done
[[ "$RESOLUTION" =~ ^[0-9]{3,4}x[0-9]{3,4}$ ]] || fail "Invalid DESKTOP_RESOLUTION '$RESOLUTION' (expected WIDTHxHEIGHT)."
[[ "$DEPTH" =~ ^(16|24|32)$ ]] || fail "Invalid DESKTOP_DEPTH '$DEPTH' (use 16, 24, or 32)."

NOVNC_ROOT=""
for candidate in /usr/share/novnc /usr/share/noVNC; do
  if [[ -f "$candidate/vnc.html" ]]; then NOVNC_ROOT="$candidate"; break; fi
done
[[ -n "$NOVNC_ROOT" ]] || fail "Could not find noVNC's vnc.html under /usr/share. Rebuild the container."

uid="$(id -u)"
process_running() { pgrep -u "$uid" -x "$1" >/dev/null 2>&1; }

# The virtual X server listens only on its local Unix socket (TCP is disabled).
if ! process_running Xvfb; then
  log "Starting virtual display $DISPLAY_NUMBER at ${RESOLUTION}x${DEPTH}."
  nohup Xvfb "$DISPLAY_NUMBER" -screen 0 "${RESOLUTION}x${DEPTH}" -nolisten tcp -ac +extension GLX +render -noreset \
    >"$LOG_DIR/xvfb.log" 2>&1 </dev/null &
fi
export DISPLAY="$DISPLAY_NUMBER"

ready=0
for _ in $(seq 1 30); do
  if xdpyinfo -display "$DISPLAY_NUMBER" >/dev/null 2>&1; then ready=1; break; fi
  sleep 1
done
[[ "$ready" -eq 1 ]] || fail "Xvfb did not become ready; inspect $LOG_DIR/xvfb.log."

# Create or repair the VNC authentication file. x11vnc passwords are limited to 8 characters.
if [[ ! -s "$PASS_FILE" ]]; then
  openssl rand -hex 4 > "$PASS_FILE"
fi
chmod 600 "$PASS_FILE"
password="$(tr -d '\r\n' < "$PASS_FILE")"
[[ "$password" =~ ^[0-9a-fA-F]{8}$ ]] || fail "The saved VNC password is malformed. Run bash .devcontainer/reset-password.sh."
if [[ ! -s "$AUTH_FILE" ]]; then
  x11vnc -storepasswd "$password" "$AUTH_FILE" >/dev/null
fi
chmod 600 "$AUTH_FILE"

if ! process_running xfce4-session; then
  log "Starting XFCE desktop session."
  nohup dbus-launch --exit-with-session startxfce4 >"$LOG_DIR/xfce.log" 2>&1 </dev/null &
fi

if ! process_running x11vnc; then
  log "Starting localhost-only VNC server on port $VNC_PORT."
  nohup x11vnc -display "$DISPLAY_NUMBER" -rfbauth "$AUTH_FILE" -rfbport "$VNC_PORT" -localhost \
    -forever -shared -repeat -noxdamage -quiet >"$LOG_DIR/x11vnc.log" 2>&1 </dev/null &
fi

if ! pgrep -u "$uid" -f '[w]ebsockify.*6080' >/dev/null 2>&1; then
  log "Starting browser gateway on port $NOVNC_PORT."
  nohup websockify --web="$NOVNC_ROOT" "0.0.0.0:${NOVNC_PORT}" "127.0.0.1:${VNC_PORT}" \
    >"$LOG_DIR/websockify.log" 2>&1 </dev/null &
fi

# Add desktop launchers without replacing existing user files.
mkdir -p "$HOME/Desktop"
create_launcher() {
  local file="$1" name="$2" exec_line="$3" icon="$4"
  if [[ ! -e "$HOME/Desktop/$file" ]]; then
    cat > "$HOME/Desktop/$file" <<LAUNCHER
[Desktop Entry]
Type=Application
Name=$name
Exec=$exec_line
Icon=$icon
Terminal=false
Categories=Utility;
LAUNCHER
    chmod 700 "$HOME/Desktop/$file"
  fi
}
create_launcher "Firefox.desktop" "Firefox Web Browser" "firefox-esr" "firefox-esr"
create_launcher "Files.desktop" "File Manager" "thunar" "org.xfce.thunar"
create_launcher "Terminal.desktop" "Terminal" "xfce4-terminal" "utilities-terminal"
create_launcher "Text Editor.desktop" "Text Editor" "mousepad" "accessories-text-editor"

ready=0
for _ in $(seq 1 30); do
  if curl --connect-timeout 2 -fsS "http://127.0.0.1:${NOVNC_PORT}/vnc.html" >/dev/null 2>&1; then ready=1; break; fi
  sleep 1
done
[[ "$ready" -eq 1 ]] || fail "noVNC did not respond on port $NOVNC_PORT; inspect $LOG_DIR/websockify.log and $LOG_DIR/x11vnc.log."

cat <<STATUS

============================================================
 BROWSER LINUX DESKTOP IS READY

 Open the Codespaces Ports tab and open port ${NOVNC_PORT}.
 noVNC page: http://localhost:${NOVNC_PORT}/vnc.html?autoconnect=true&resize=scale
 VNC password: ${password}

 SECURITY: Keep forwarded port ${NOVNC_PORT} PRIVATE.
 Raw VNC port ${VNC_PORT} is bound to localhost only and is not forwarded.
 Logs: ${LOG_DIR}
============================================================
STATUS