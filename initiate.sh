#!/usr/bin/env bash
# Guided setup for a fresh Linux account.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
export PYTHONDONTWRITEBYTECODE=1
mode=${1:-install}
case "$mode" in
    -h|--help) printf '%s\n' './initiate.sh                Guided installation' './initiate.sh --dry-run      Preview without changes' './initiate.sh --no-packages  Use installed dependencies'; exit 0 ;;
    install|--dry-run|--no-packages) ;;
    *) printf 'Unknown option. Try ./initiate.sh --help\n' >&2; exit 2 ;;
esac
if [[ $EUID == 0 && $mode != --dry-run ]]; then
    printf 'Run ./initiate.sh as your regular desktop user. The package manager will ask for privileges.\n' >&2
    exit 1
fi
if ! command -v python3 >/dev/null; then
    if [[ $mode != install ]]; then printf 'Python 3 is needed to run setup.\n' >&2; exit 1; fi
    admin=sudo
    if ! command -v sudo >/dev/null; then admin=doas; fi
    if command -v pacman >/dev/null; then "$admin" pacman -S --needed python
    elif command -v apt-get >/dev/null; then "$admin" apt-get install python3
    elif command -v dnf >/dev/null; then "$admin" dnf install python3
    elif command -v zypper >/dev/null; then "$admin" zypper install python3
    else printf 'Install Python 3 and rerun this script.\n' >&2; exit 1; fi
fi
exec python3 tui/bootstrap.py "$mode"
