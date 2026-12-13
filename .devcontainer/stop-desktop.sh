#!/usr/bin/env bash
set -Eeuo pipefail
uid="$(id -u)"
stop_exact() {
  local process="$1"
  pkill -TERM -u "$uid" -x "$process" 2>/dev/null || true
}
stop_pattern() {
  local pattern="$1"
  local pids
  pids="$(pgrep -u "$uid" -f "$pattern" || true)"
  if [[ -n "$pids" ]]; then kill -TERM $pids 2>/dev/null || true; fi
}
# Stop only processes owned by this Codespaces user.
stop_pattern '[w]ebsockify.*6080'
for process in x11vnc xfce4-session xfce4-panel xfdesktop xfsettingsd xfconfd Xvfb; do
  stop_exact "$process"
done
sleep 1
stop_pattern '[s]tartxfce4'
echo "Desktop stopped. Your workspace and home files were left untouched."
echo "Restart with: bash .devcontainer/start-desktop.sh"