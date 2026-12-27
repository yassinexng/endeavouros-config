#!/bin/sh
# Resolve a sound once; use native clients before falling back to ffplay.
set -eu
case "${1:-}" in ""|.|..|*/*) exit 1 ;; esac
case "${2:-}" in ""|.|..|*/*) exit 1 ;; esac
for theme in "$1" freedesktop; do
    for dir in "${XDG_DATA_HOME:-$HOME/.local/share}" /usr/local/share /usr/share; do
        for ext in oga ogg wav; do
            file="$dir/sounds/$theme/stereo/$2.$ext"
            [ -r "$file" ] || continue
            for player in pw-play paplay; do
                if command -v "$player" >/dev/null; then exec "$player" "$file"; fi
            done
            if command -v ffplay >/dev/null; then exec ffplay -loglevel error -nodisp -autoexit "$file"; fi
            exit 0
        done
    done
    [ "$theme" != freedesktop ] || break
done
