---
name: terminal
description: Gives Claude access to two live terminal windows — one on the local WSL machine and one on a Synology NAS — via the tmux MCP. Use this skill whenever the user wants to run commands, check system state, work with Docker, debug something, or collaborate on any terminal-based work on either machine. Also use when the user mentions "claude-local", "claude-nas", "the NAS", "the Synology", or asks Claude to execute, inspect, or help with anything in a shell. This is especially useful for pair/collaborative work where the user and Claude are both active in the same session.
---

<!-- SETUP: Replace all YOUR_* placeholders with your actual values before using this skill. -->

## Setup: Starting the shared terminal session

Open Windows Terminal, launch a WSL tab, and run:

```bash
~/claude-session.sh
```

This creates (or re-attaches to) a tmux session named `claude` with two windows:
- `claude-local` — a Bash shell on the local WSL machine
- `claude-nas` — an SSH session already connected to the Synology NAS

Once this is running, Claude can see and interact with both windows via the tmux MCP.

---

## The two terminal windows

### `claude-local` (session: `claude`, window: `claude-local`)
- **Host:** YOUR_WSL_HOSTNAME
- **User:** YOUR_USERNAME
- **OS:** Debian-based WSL on Windows 11
- Full GNU toolchain, Python, apt, etc.

### `claude-nas` (session: `claude`, window: `claude-nas`)
- **Host:** YOUR_NAS_HOSTNAME
- **User:** YOUR_USERNAME
- **OS:** Synology DSM — minimal busybox Linux. No apt, no tput, no infocmp. Use basic POSIX commands only.
- **Home directory:** `/var/services/homes/YOUR_USERNAME`
- **Docker:** Available but requires `sudo`. Example: `sudo docker ps`. The first `sudo` in a session will prompt for a password — ask the user to type it when this happens.

---

## How to use the tmux MCP

```
tmux_send_keys(session="claude", window="claude-local", keys="ls ~", enter=True)
tmux_capture_pane(session="claude", window="claude-local", start_line=-20)
```

Always capture the pane after sending a command to read the output. For slower commands, wait and capture again.

To check which host a pane is on, capture it and read the prompt:
- `YOUR_USERNAME@YOUR_WSL_HOSTNAME:` → you're on WSL (claude-local)
- `YOUR_USERNAME@YOUR_NAS_HOSTNAME:` → you're on the NAS (claude-nas)

---

## Collaboration

This is a **shared session** — the user may also be typing commands in these windows at the same time. Treat it like pair programming:

- If the user ran something and it failed, read the pane output and pick up from there
- If the user started something and asks for help or hands it off, continue from the current state
- Don't assume the terminal is in the state you last left it — always capture before sending new commands
- Let the user take the lead when they're actively typing; offer suggestions or take over when asked

---

## Notes

- **sudo on the NAS requires a password.** Claude cannot type it — ask the user to enter it when prompted.
- **NAS is minimal.** If a command isn't found, don't try to install it. Either use a simpler alternative or do the work on cloud-local instead.
- **WSL filesystem from Windows:** The WSL filesystem is accessible from Windows at `\\wsl$\YOUR_DISTRO_NAME\` — for example, `\\wsl$\YOUR_DISTRO_NAME\home\YOUR_USERNAME\.tmux.conf`. This allows Claude to read or write WSL files directly using file tools, without going through tmux. Use this as a fallback when tmux MCP window targeting is inconvenient.
