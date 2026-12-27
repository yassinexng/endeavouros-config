#!/usr/bin/env bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -n "${ILLOGICAL_IMPULSE_VIRTUAL_ENV:-}" ] && [ -f "${ILLOGICAL_IMPULSE_VIRTUAL_ENV}/bin/activate" ]; then
    source "${ILLOGICAL_IMPULSE_VIRTUAL_ENV}/bin/activate"
    GIO_USE_VFS=local "$SCRIPT_DIR/thumbgen.py" "$@"
    THUMBGEN_EXIT_CODE=$?
    deactivate
    exit $THUMBGEN_EXIT_CODE
else
    # Venv not available — fall through to magick fallback
    exit 1
fi
