#!/bin/sh
# Archive the shell-only deployment; leave all settings and services alone.
set -eu
cd "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
[ -f ii/.inkit-deployment ] && [ ! -L ii ] && [ ! -e ii.removed ] && [ ! -L ii.removed ] || {
    printf '%s\n' 'Expected a real ii directory and an unused ii.removed path.' >&2
    exit 1
}
mv -T --no-clobber ii ii.removed
