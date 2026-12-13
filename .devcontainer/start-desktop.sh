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
  for logfile in xvfb.log xfce.log x11vnc.log websockify.log; do
    if [[ -s "$LOG_DIR/$logfile" ]]; then
      printf '\n--- %s (last 25 lines) ---\n' "$logfile" >&2
      tail -n 25 "$LOG_DIR/$logfile" >&2 || true
    fi
  done
  exit 1
}

for cmd in Xvfb xdpyinfo dbus-launch startxfce4 x11vnc websockify openssl curl python3 pgrep; do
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
port_ready() {
  python3 - "$1" <<'PY'
import socket, sys
s = socket.socket()
s.settimeout(1)
try:
    s.connect(("127.0.0.1", int(sys.argv[1])))
    print("ready")
except OSError:
    sys.exit(1)
finally:
    s.close()
PY
}
wait_for_port() {
  local port="$1"
  for _ in $(seq 1 30); do
    port_ready "$port" >/dev/null 2>&1 && return 0
    sleep 1
  done
  return 1
}

# Start a per-Codespace X display. X11 TCP access is disabled.
if ! xdpyinfo -display "$DISPLAY_NUMBER" >/dev/null 2>&1; then
  log "Starting virtual display $DISPLAY_NUMBER at $RESOLUTION x $DEPTH."
  nohup Xvfb "$DISPLAY_NUMBER" -screen 0 "${RESOLUTION}x${DEPTH}" -nolisten tcp -ac +extension GLX +render -noreset \
    >"$LOG_DIR/xvfb.log" 2>&1 </dev/null &
  ready=0
  for _ in $(seq 1 30); do
    if xdpyinfo -display "$DISPLAY_NUMBER" >/dev/null 2>&1; then ready=1; break; fi
    sleep 1
  done
  [[ "$ready" -eq 1 ]] || fail "Xvfb did not become ready on $DISPLAY_NUMBER."
else
  log "Using existing X display $DISPLAY_NUMBER."
fi
export DISPLAY="$DISPLAY_NUMBER"

# x11vnc's password format is limited to eight characters; use random hex.
if [[ ! -s "$PASS_FILE" ]]; then openssl rand -hex 4 > "$PASS_FILE"; fi
chmod 600 "$PASS_FILE"
password="$(tr -d '\r\n' < "$PASS_FILE")"
[[ "$password" =~ ^[0-9a-fA-F]{8}$ ]] || fail "Saved VNC password is malformed. Run bash .devcontainer/reset-password.sh."
if [[ ! -s "$AUTH_FILE" ]]; then
  x11vnc -storepasswd "$password" "$AUTH_FILE" >/dev/null || fail "Could not create x11vnc password file."
fi
chmod 600 "$AUTH_FILE"

if ! process_running xfce4-session; then
  log "Starting XFCE desktop session."
  nohup dbus-launch --exit-with-session startxfce4 >"$LOG_DIR/xfce.log" 2>&1 </dev/null &
fi

# Do not mistake a healthy noVNC HTML page for a working VNC backend.
if ! port_ready "$VNC_PORT"; then
  if process_running x11vnc; then
    log "An x11vnc process exists but port $VNC_PORT is not accepting connections; restarting it."
    pkill -TERM -u "$uid" -x x11vnc 2>/dev/null || true
    sleep 1
  fi
  log "Starting authenticated VNC backend on localhost:$VNC_PORT."
  nohup x11vnc -display "$DISPLAY_NUMBER" -rfbauth "$AUTH_FILE" -rfbport "$VNC_PORT" -localhost \
    -forever -shared -repeat -noxrecord -noxfixes -noxdamage -quiet \
    >"$LOG_DIR/x11vnc.log" 2>&1 </dev/null &
fi
wait_for_port "$VNC_PORT" || fail "VNC backend did not listen on 127.0.0.1:$VNC_PORT. The browser page can load without this backend; inspect x11vnc.log above."

# Start the noVNC static web app and WebSocket proxy.
if ! curl --connect-timeout 2 -fsS "http://127.0.0.1:$NOVNC_PORT/vnc.html" >/dev/null 2>&1; then
  pids="$(pgrep -u "$uid" -f '[w]ebsockify.*' || true)"
  if [[ -n "$pids" ]]; then kill -TERM $pids 2>/dev/null || true; sleep 1; fi
  log "Starting noVNC web gateway on 0.0.0.0:$NOVNC_PORT."
  nohup websockify --web="$NOVNC_ROOT" "0.0.0.0:$NOVNC_PORT" "127.0.0.1:$VNC_PORT" \
    >"$LOG_DIR/websockify.log" 2>&1 </dev/null &
fi
wait_for_port "$NOVNC_PORT" || fail "noVNC gateway did not listen on port $NOVNC_PORT."
curl --connect-timeout 2 -fsS "http://127.0.0.1:$NOVNC_PORT/vnc.html" >/dev/null \
  || fail "noVNC does not serve vnc.html on port $NOVNC_PORT."

# Add launchers only when they do not already exist.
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

cat <<STATUS

============================================================
 BROWSER LINUX DESKTOP IS READY

 Open the Codespaces Ports tab and open port $NOVNC_PORT.
 If needed, use: /vnc.html?autoconnect=true&resize=scale&path=websockify
 VNC password: $password

 SECURITY: Keep forwarded port $NOVNC_PORT PRIVATE.
 Raw VNC port $VNC_PORT is bound to localhost only and is not forwarded.
 Logs: $LOG_DIR
============================================================
STATUS