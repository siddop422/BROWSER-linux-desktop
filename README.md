# BROWSER Linux Desktop

A real XFCE Linux desktop running inside **GitHub Codespaces**, displayed in your normal browser using **noVNC**. This is a graphical Linux environment with keyboard and mouse input, not a fake desktop webpage and not merely a terminal.

## Included desktop and applications

- XFCE desktop and application menu
- Firefox ESR web browser
- Thunar file manager
- XFCE Terminal and Mousepad text editor
- Ristretto image viewer and File Roller archive manager
- XFCE task manager, fonts, Git, Python 3, curl, wget, htop, unzip/zip and common utilities
- noVNC browser gateway with keyboard, mouse, scaling and clipboard controls

## Launch your browser desktop

1. Open this repository: https://github.com/siddop422/BROWSER-linux-desktop.
2. Select **Code → Codespaces → Create codespace on main**. You can also use https://github.com/siddop422/BROWSER-linux-desktop/codespaces/new.
3. Let the first dev-container build finish. It downloads and installs the XFCE and browser packages; the first build may take several minutes.
4. When the Codespace opens, select the **Ports** tab.
5. Find **6080 — Linux Desktop (noVNC)** and open its forwarded address in a browser tab.
6. In noVNC, click **Connect** if it does not connect automatically. Enter the VNC password printed by the desktop startup command.

**Keep port 6080 private.** Codespaces forwarded ports are private by default. Do not switch this remote desktop to Public: a public noVNC page could expose the desktop login surface to anyone who knows its URL. Only port 6080 is forwarded. The raw VNC port 5900 listens on localhost inside the container and is not forwarded.

## First login and controls

- Use the XFCE application menu or desktop shortcuts to launch Firefox, Files, Terminal and Text Editor.
- Use your normal keyboard and mouse. noVNC has a side toolbar with clipboard and special-key controls.
- For a smaller or slower browser window, noVNC's scaling option can fit the remote screen to the browser tab.
- Clipboard synchronization behavior depends on the browser; use noVNC's clipboard panel when normal copy/paste does not transfer between the local browser and remote desktop.

## Manage the desktop

Run commands in the Codespaces terminal, from the repository root:

```bash
bash .devcontainer/start-desktop.sh
bash .devcontainer/status-desktop.sh
bash .devcontainer/diagnostics.sh
bash .devcontainer/stop-desktop.sh
bash .devcontainer/reset-password.sh
```

The password is generated randomly on first start and stored at `~/.config/codespace-desktop/vnc.pass` with owner-only permissions. The x11vnc authentication file is stored beside it. Do not commit either file or share the password publicly. Logs are stored in `~/.local/state/codespace-desktop/logs/`.

## Customize resolution

The default remote display is 1366×768 at 24-bit color. Set the values before starting the script to use a smaller display:

```bash
DESKTOP_RESOLUTION=1280x720 bash .devcontainer/start-desktop.sh
```

Or use `DESKTOP_RESOLUTION=1024x768` for a lighter screen. The display setting applies when Xvfb is first created; stop and restart the desktop after changing it.

## Rebuild after changing container packages

If you change `.devcontainer/Dockerfile` or `.devcontainer/devcontainer.json`, use the Codespaces command palette and choose **Codespaces: Rebuild Container**. A full rebuild is required for newly added apt packages.

## Troubleshooting

1. Run `bash .devcontainer/diagnostics.sh` in the Codespaces terminal.
2. If noVNC is unavailable, run `bash .devcontainer/start-desktop.sh` and refresh port 6080.
3. Check `~/.local/state/codespace-desktop/logs/xvfb.log`, `xfce.log`, `x11vnc.log` and `websockify.log`.
4. If the password is rejected, run `bash .devcontainer/reset-password.sh` and use the newly printed password.
5. If the screen is blank, restart with `bash .devcontainer/stop-desktop.sh` followed by `bash .devcontainer/start-desktop.sh`.

## Important limitations

This runs a Linux desktop **inside a GitHub Codespaces development container**. It is not a Windows VM or a dedicated persistent cloud computer. It does not promise hardware GPU acceleration, direct USB passthrough, webcam/microphone access, audio playback, Android emulation, unlimited uptime or free unlimited usage. Codespaces can stop after inactivity, and availability, machine size, storage and usage are governed by your GitHub plan and quota. Your workspace files remain in the Codespace, but you should still commit or back up important work.

## Build and test prompt

See [BUILD_PROMPT.md](BUILD_PROMPT.md) for a detailed coding-agent prompt to extend, test and troubleshoot the desktop without replacing the working implementation with a mockup.
