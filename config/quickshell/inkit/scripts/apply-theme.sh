#!/bin/sh
set -eu
mode=${1:-fixed}
case "$mode" in
    fixed|wallpaper|dynamic) exec qs -c inkit ipc call inkFx theme "$mode" ;;
    adapter) shift; exec python3 "$(dirname "$0")/ink_theme_adapter.py" apply "$@" ;;
    *) printf '%s\n' 'Usage: sh scripts/apply-theme.sh [fixed|wallpaper|dynamic|adapter NAME NEW_DIR [--palette FILE]]' >&2; exit 2 ;;
esac
