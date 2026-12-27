#!/bin/sh
set -eu
umask 077
dir=${XDG_CONFIG_HOME:-$HOME/.config}/ink
mkdir -p "$dir"
set -C
printf '%s\n' ink-ac-idle-v1 > "$dir/ac-idle.enabled"
