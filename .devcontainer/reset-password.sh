#!/usr/bin/env bash
set -Eeuo pipefail
CONFIG_DIR="$HOME/.config/codespace-desktop"
mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"
umask 077
password="$(openssl rand -hex 4)"
printf '%s' "$password" > "$CONFIG_DIR/vnc.pass"
chmod 600 "$CONFIG_DIR/vnc.pass"
x11vnc -storepasswd "$password" "$CONFIG_DIR/vnc.passwd" >/dev/null
chmod 600 "$CONFIG_DIR/vnc.passwd"
pkill -u "$(id -u)" -x x11vnc 2>/dev/null || true
bash .devcontainer/start-desktop.sh