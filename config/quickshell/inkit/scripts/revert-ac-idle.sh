#!/bin/sh
set -eu
hook=${XDG_CONFIG_HOME:-$HOME/.config}/ink/ac-idle.enabled
[ ! -L "$hook" ] || exit 1
[ -e "$hook" ] || exit 0
[ -f "$hook" ] && [ "$(cat "$hook")" = ink-ac-idle-v1 ] || exit 1
unlink "$hook"
