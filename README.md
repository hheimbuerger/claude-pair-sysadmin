# claude-pair-sysadmin

A setup for doing shell work collaboratively with Claude — across two machines simultaneously. Claude can read terminal output, run commands, and help debug, while you stay in control in the same live session.

Think of it as pair programming, but for the terminal.

---

## Architecture

A tmux session runs in WSL on your Windows machine with two named windows:

- **`claude-local`** — a shell on your local WSL machine
- **`claude-nas`** — an SSH session connected to your Synology NAS

Claude connects to both via the tmux MCP, which lets it send keystrokes and read terminal output. You and Claude are looking at the same windows — either of you can type.

---

## Prerequisites

- Windows 11 with WSL2
- Node.js installed on Windows (to run the MCP server)
- A Debian-based WSL distro (e.g. [Pengwin](https://www.pengwin.dev/))
- `tmux` installed in WSL: `sudo apt install tmux`
- A Synology NAS (or any SSH-accessible Linux server)
- [Claude Code](https://claude.ai/code) installed

---

## Setup

### 1. Install the tmux MCP

In Claude Code, add the [tmux MCP server](https://github.com/audibleblink/tmux-mcp-server). The exact command depends on your Claude Code version, but it typically looks like:

```json
{
  "mcpServers": {
    "tmux": {
      "command": "npx",
      "args": ["-y", "@audibleblink/tmux-mcp-server"]
    }
  }
}
```

Add this to your Claude Code MCP config (usually `~/.claude/mcp.json` or via `claude mcp add`).

### 2. Install the Claude skill

Copy `skill/SKILL.md` to your Claude Code skills directory:

```
~/.claude/skills/terminal/SKILL.md   (WSL/Mac/Linux)
C:\Users\<you>\.claude\skills\terminal\SKILL.md   (Windows)
```

Open the file and replace the placeholder values (see below) with your actual machine details. Then restart Claude Code for the skill to load.

### 3. Set up SSH key authentication to the NAS

On your WSL machine, generate a keypair if you don't have one:

```bash
ssh-keygen -t rsa -b 4096
```

> **Note:** SSH won't accept keys stored on the Windows filesystem (e.g. `/mnt/c/...`) because the permissions are too open. Store keys under the WSL native filesystem (`~/.ssh/`) and `chmod 600` them.

Copy your public key to the NAS:

```bash
ssh-copy-id -p YOUR_SSH_PORT YOUR_USERNAME@YOUR_NAS_HOSTNAME
```

Or manually append `~/.ssh/id_rsa.pub` to `/var/services/homes/YOUR_USERNAME/.ssh/authorized_keys` on the NAS, with `chmod 600 authorized_keys` and `chmod 700 ~/.ssh`.

### 4. Configure SSH

Add the following block to `~/.ssh/config` on your WSL machine, replacing the placeholders:

```
Host YOUR_NAS_HOSTNAME
    IdentityFile ~/.ssh/id_rsa
    Port YOUR_SSH_PORT
    User YOUR_USERNAME
    SetEnv TERM=xterm
```

The `SetEnv TERM=xterm` line is important — Synology DSM runs a minimal busybox environment that doesn't have `tmux-256color` in its terminfo database. Setting `TERM=xterm` ensures backspace and other control keys work correctly over SSH.

### 5. Configure tmux

Append to `~/.tmux.conf` in WSL:

```
set -g mouse on
```

This makes the scroll wheel scroll the tmux scrollback buffer instead of being passed through to the shell as arrow keys (command history navigation). To select text for copying to the system clipboard, hold **Shift** while clicking and dragging.

### 6. Install the startup script

Copy `scripts/claude-session.sh` to `~/claude-session.sh` in WSL, then make it executable:

```bash
chmod +x ~/claude-session.sh
```

Open the file and replace `YOUR_NAS_HOSTNAME` with the hostname from your SSH config.

### 7. Start the session

In Windows Terminal, open a WSL tab and run:

```bash
~/claude-session.sh
```

This creates (or re-attaches to) a tmux session named `claude` with both windows. Leave this terminal open.

### 8. Start Claude Code and use the skill

In Claude Code, the `terminal` skill will trigger automatically when you ask Claude to do shell work, or you can invoke it explicitly with `/terminal`.

---

## Files in this repo

| File | Description |
|------|-------------|
| `README.md` | This file |
| `skill/SKILL.md` | Claude Code skill that gives Claude context about the two terminal windows |
| `scripts/claude-session.sh` | Startup script to create the tmux session |
| `config/ssh-config-snippet` | SSH config block to add to `~/.ssh/config` |
| `config/tmux.conf` | tmux config additions |

---

## How it works in practice

Once the session is running and the skill is loaded, Claude knows about both windows, how to send commands, and how to read output. You can say things like:

- "Check what Docker containers are running on the NAS"
- "How did I get the parameters on this local ffmpeg run wrong?"
- "Can you help me debug why this cron job isn't firing?"
- "Run this script on the NAS and tell me if it errors"

Claude will use `tmux_send_keys` to run commands and `tmux_capture_pane` to read the output, always confirming what it sees before acting.

---

## Notes

- **sudo on the NAS requires a password.** Claude can't type it — you'll need to enter it yourself when prompted.
- **The NAS is minimal.** Synology DSM runs a trimmed-down busybox. No `apt`, no `tput`, no `infocmp`. If a tool is missing, use a simpler alternative or do the work on the local machine.
- **WSL files are accessible from Windows** at `\\wsl$\YOUR_DISTRO_NAME\` — for example, `\\wsl$\WLinux\home\YOUR_USERNAME\`. This is useful for Claude to read or write WSL files directly using file tools, without going through tmux.
