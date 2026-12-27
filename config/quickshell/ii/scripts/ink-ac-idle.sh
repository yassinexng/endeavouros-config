#!/bin/sh
# Lock across shell instances; the daemon releases the client-owned hold on exit.
set -eu
: "${XDG_RUNTIME_DIR:?}"
exec flock -n -F "$XDG_RUNTIME_DIR/ink-ac-idle.lock" sh -c '
    set -eu
    hook=${XDG_CONFIG_HOME:-$HOME/.config}/ink/ac-idle.enabled
    [ -f "$hook" ] && [ "$(cat "$hook")" = ink-ac-idle-v1 ] || exit 0
    [ "$(powerprofilesctl get)" = balanced ] || exit 0
    exec powerprofilesctl launch --profile performance --appid org.inkit.ACIdle --reason "AC idle" sleep 20
'
