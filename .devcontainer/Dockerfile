FROM mcr.microsoft.com/devcontainers/base:bookworm

ARG DEBIAN_FRONTEND=noninteractive

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       dbus dbus-x11 dbus-user-session \
       xfce4 xfce4-terminal xfce4-taskmanager xfce4-whiskermenu-plugin \
       thunar thunar-archive-plugin mousepad ristretto file-roller \
       firefox-esr \
       xvfb x11vnc x11-utils x11-xserver-utils xauth \
       novnc websockify \
       fonts-dejavu-core fonts-liberation fonts-noto-core fonts-noto-color-emoji \
       ca-certificates curl wget git nano htop psmisc procps openssl \
       python3 python3-pip python3-venv build-essential unzip zip xterm \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

ENV DISPLAY=:0 \
    DESKTOP_RESOLUTION=1366x768 \
    DESKTOP_DEPTH=24 \
    NOVNC_PORT=6080 \
    VNC_PORT=5900

USER vscode
WORKDIR /workspaces