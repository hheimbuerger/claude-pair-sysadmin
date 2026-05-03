#!/bin/bash
# claude-session.sh
#
# Creates (or re-attaches to) a tmux session named "claude" with two windows:
#   claude-local  — a shell on this machine
#   claude-nas    — an SSH session to the Synology NAS
#
# Replace YOUR_NAS_HOSTNAME with the hostname from your ~/.ssh/config.
#
# Usage: ~/claude-session.sh

if tmux has-session -t claude 2>/dev/null; then
    tmux attach -t claude
    exit
fi

tmux new-session -d -s claude -n claude-local
tmux new-window -n claude-nas 'ssh YOUR_NAS_HOSTNAME'
tmux select-window -t claude:claude-local
tmux attach -t claude
