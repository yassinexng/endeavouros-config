#!/usr/bin/env bash
set -euo pipefail

TOKENS_FILE="$HOME/.config/hud/tokens.json"
LUA_FILE="$HOME/.config/hypr/hud-tokens.lua"
QML_FILE="$HOME/.config/quickshell/inkit/modules/common/HudTokens.qml"
if grep -q 'property color wallTint:' "$QML_FILE"; then
    python3 - "$TOKENS_FILE" "$QML_FILE" <<'PY'
import json, re, sys
with open(sys.argv[1]) as f:
    tokens = json.load(f)
with open(sys.argv[2]) as f:
    ink = f.read()
for name, value in [('dockWidth', tokens['dock']['width']), ('dockExclusiveZone', tokens['dock']['exclusive_zone']),
                    ('gapsIn', tokens['gaps']['in']), ('gapsOut', tokens['gaps']['out'])]:
    if not re.search(rf'property int {name}: {value}\b', ink):
        raise SystemExit(f'Ink layout mismatch: {name}')
if 'property color accent:' not in ink:
    raise SystemExit('Missing wallpaper accent')
PY
    QML_FILE="${QML_FILE%/*}/BaseTokens.qml"
fi
STATE_COLORS="$HOME/.local/state/quickshell/user/generated/colors.json"

echo "=== Verifying Token Parity ==="

if ! command -v jq >/dev/null 2>&1; then
    echo "Error: jq is required for parity check" >&2
    exit 1
fi

python3 -c "
import json, re, sys

with open('$TOKENS_FILE') as f:
    tokens = json.load(f)

# 1. Verify Lua output
with open('$LUA_FILE') as f:
    lua_text = f.read()

for color_name, hex_val in tokens['palette'].items():
    clean_hex = hex_val.lstrip('#')
    expected_rgba = f'rgba({clean_hex}ff)'
    if expected_rgba not in lua_text:
        print(f'PARITY ERROR: {color_name} ({expected_rgba}) not found in $LUA_FILE', file=sys.stderr)
        sys.exit(1)

print('  [PASS] Hyprland Lua palette matches tokens.json')

# 2. Verify QML output
with open('$QML_FILE') as f:
    qml_text = f.read()

for color_name, hex_val in tokens['palette'].items():
    if hex_val not in qml_text:
        print(f'PARITY ERROR: {color_name} ({hex_val}) not found in $QML_FILE', file=sys.stderr)
        sys.exit(1)

for step_name, step_data in tokens['derived_surfaces'].items():
    if step_data['hex'] not in qml_text:
        print(f'PARITY ERROR: {step_name} ({step_data[\"hex\"]}) not found in $QML_FILE', file=sys.stderr)
        sys.exit(1)

print('  [PASS] Quickshell QML tokens match tokens.json')

# 3. Verify Pinned Colors JSON
with open('$STATE_COLORS') as f:
    state_data = json.load(f)

for role_name, hex_val in tokens['roles'].items():
    # Convert role name to snake_case
    clean_role = role_name[2:] if role_name.startswith('m3') else role_name
    s1 = re.sub('(.)([A-Z][a-z]+)', r'\1_\2', clean_role)
    snake_key = re.sub('([a-z0-9])([A-Z])', r'\1_\2', s1).lower()

    if state_data.get(snake_key) != hex_val:
        print(f'PARITY ERROR: role {snake_key} is {state_data.get(snake_key)}, expected {hex_val}', file=sys.stderr)
        sys.exit(1)

print(f'  [PASS] All {len(tokens[\"roles\"])} Material roles pinned in colors.json match tokens.json')
print('=== PARITY VERIFIED: All outputs match single source of truth ===')
"
