# BUILD PROMPT — Make this Codespace a complete browser-operated Linux PC

You are a senior Linux desktop, container, Codespaces and remote-access engineer. Work directly in this repository. The goal is a dependable graphical Linux desktop that I can operate from a normal browser using GitHub Codespaces.

## Starting architecture

This repository implements a real XFCE desktop using Xvfb, x11vnc, noVNC and websockify. Read the whole repository before changing anything. Preserve working behavior, workspace data, the current port model and the non-root vscode user. Do not replace the system with a fake HTML desktop, screenshots, a terminal-only web page or a mock UI.

## User experience goal

After creating a Codespace from main, the desktop should start automatically. I should open the Ports tab, click port 6080, and receive an interactive desktop in my browser. I must be able to use keyboard and mouse, launch a real browser, browse websites, create/edit/move files, open a terminal, install ordinary user-space tools where permitted, and manage applications.

## Requirements

1. Keep the devcontainer reproducible and non-interactive. Install lightweight XFCE, Firefox ESR, Thunar, XFCE Terminal, Mousepad, an image viewer, archive manager, task manager, fonts and practical command-line utilities.
2. Start the desktop automatically through the Codespaces devcontainer lifecycle. Keep manual start, stop, status, diagnostics and password-reset commands documented.
3. Use Xvfb for a virtual 1366x768x24 display by default. Support smaller resolution overrides such as 1280x720 and 1024x768.
4. Use x11vnc with password authentication and -localhost. Never expose raw VNC port 5900 through Codespaces forwarding.
5. Expose noVNC/websockify through forwarded port 6080 only. Keep the forwarded port private by default; never set it public. Generate a random VNC password on first start, persist it safely in the user's home directory, and print it on desktop startup. Never hard-code a default password.
6. Make startup idempotent: running start twice must not create duplicate Xvfb, XFCE, x11vnc or websockify processes. Handle stale processes and report failures clearly.
7. Store logs in ~/.local/state/codespace-desktop/logs/. Never store credentials in the repository, workspace or logs.
8. Provide desktop launchers for Firefox, file manager, terminal and text editor without overwriting user customizations.
9. Make noVNC usable at common screen sizes. Document scaling, clipboard transfer and special-key controls; do not claim clipboard behavior is identical across browsers.
10. Do not require systemd, privileged Docker-in-Docker, local VNC software, local dependencies, GPU, or sudo during normal startup.
11. Preserve /workspaces and user home data during desktop restarts. Never delete user files in cleanup scripts.
12. Prefer lightweight packages. Do not install KDE/GNOME, office suites, Android emulators or heavyweight daemons by default.

## Security

- Run the graphical session as vscode, not root.
- Disable X server TCP listening.
- Bind x11vnc to localhost and require a random password.
- Do not forward 5900. Forward only 6080.
- Keep noVNC private. Explain that VNC password authentication is additional protection, not a substitute for Codespaces authentication.
- Set restrictive permissions on password files. Never print the saved password in diagnostics.
- Never place tokens, credentials or personal information in source code, Git history or logs.

## Verification checklist

Run what is possible in the current environment and distinguish checks actually executed from tests that require a live Codespace:

1. Validate every shell script with bash -n.
2. Parse .devcontainer/devcontainer.json as JSON.
3. Confirm only 6080 appears in forwardPorts and 5900 does not.
4. Confirm x11vnc uses -localhost and raw VNC is not forwarded.
5. Verify noVNC files and required binaries are checked before success is reported.
6. Confirm start is idempotent, stop is scoped to processes owned by the current user, and restart preserves workspace files.
7. Confirm password generation, persistence and restrictive permissions by inspection or tests that do not reveal the secret.
8. Where a working Codespace is available, build cleanly; run start twice; check the HTTP noVNC page; inspect listeners; test Firefox, Thunar, Terminal and Mousepad; test stop/restart; inspect logs.
9. If live GUI tests cannot run, say so. Never claim that the desktop was browser-tested when it was not.
10. Fix all reproducible failures. Keep CI checks lightweight and useful.

## Deliverables

- Updated .devcontainer/devcontainer.json and Dockerfile.
- Reliable start, stop, status, diagnostics and password-reset scripts.
- Automated validation workflow.
- Clear README with exact Codespaces launch steps, port 6080 instructions, security notes, commands, logs, customization and honest limitations.
- No placeholders, fake features, fake screenshots or claims of unperformed testing.

Before finishing, inspect the final diff, run all available static checks, commit working changes, and report the commit SHA, checks that passed, live tests not performed, and remaining limitations.