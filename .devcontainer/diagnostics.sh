#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo '== Desktop process and HTTP status =='
bash "$ROOT/status-desktop.sh"
echo
echo '== Required commands =='
for command_name in Xvfb xdpyinfo startxfce4 x11vnc websockify firefox-esr thunar xfce4-terminal mousepad; do
  if command -v "$command_name" >/dev/null 2>&1; then printf 'OK      %s\n' "$command_name"; else printf 'MISSING %s\n' "$command_name"; fi
done
echo
echo '== Listening sockets =='
if command -v ss >/dev/null 2>&1; then ss -ltnp 2>/dev/null | grep -E ':(5900|6080)\b' || echo 'No listener found on 5900/6080'; else echo 'ss is not installed'; fi
echo
echo '== Recent logs =='
LOG_DIR="$HOME/.local/state/codespace-desktop/logs"
for logfile in "$LOG_DIR"/*.log; do
  [[ -f "$logfile" ]] || continue
  echo "--- $logfile"
  tail -n 20 "$logfile"
done