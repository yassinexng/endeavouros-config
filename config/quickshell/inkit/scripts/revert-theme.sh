#!/bin/sh
set -eu
if [ "${1:-}" = adapter ]; then
    shift
    exec python3 "$(dirname "$0")/ink_theme_adapter.py" revert "$@"
fi
exec qs -c inkit ipc call inkFx theme dynamic
