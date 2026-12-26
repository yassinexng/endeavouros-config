#!/usr/bin/env bash
# Hyprland + Quickshell dots installer (thin wrapper over tui/setup.py).
#
#   ./install.sh                TUI on a TTY, headless full apply otherwise
#   ./install.sh --tui          force the TUI
#   ./install.sh --apply        headless full apply (saved choices)
#   ./install.sh --apply --preset minimal --dry-run
#   ./install.sh --check        report drift / missing packages
#   ./install.sh --list         list components
#
# Deploying backs up any existing target dir to
# ~/.config-backups/dots_<timestamp>/ first (same as the old installer).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

if [ $# -eq 0 ]; then
    if [ -t 0 ]; then
        exec python3 tui/setup.py
    else
        exec python3 tui/setup.py --apply
    fi
fi

if [ "$1" = "--tui" ]; then
    shift
    exec python3 tui/setup.py "$@"
fi

exec python3 tui/setup.py "$@"
