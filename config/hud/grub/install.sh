#!/usr/bin/env bash
# Install the monochrome GRUB theme and apply the 10-second boot menu.
# Run: sudo bash ~/.config/hud/grub/install.sh
set -euo pipefail

if [ "${EUID}" -ne 0 ]; then
    echo "This script must be run as root: sudo bash $0" >&2
    exit 1
fi

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/monochrome"
DEST="/boot/grub/themes/monochrome"

if [ ! -f "$SRC/theme.txt" ]; then
    echo "Theme sources not found in $SRC" >&2
    exit 1
fi

install -d -m 755 "$DEST"
install -m 644 "$SRC/theme.txt" "$DEST/theme.txt"
install -m 644 "$SRC/background.png" "$DEST/background.png"
install -m 644 "$SRC"/select_*.png "$DEST/"
install -m 644 "$SRC"/dejavu_*.pf2 "$DEST/"
chmod 755 "$DEST"
find "$DEST" -type f -exec chmod 644 {} +

# Keep configuration in a drop-in so /etc/default/grub stays untouched.
install -d -m 755 /etc/default/grub.d
cat > /etc/default/grub.d/99-monochrome.cfg <<'EOF'
# Monochrome GRUB theme, managed by ~/.config/hud/grub/install.sh
GRUB_TIMEOUT=10
GRUB_TIMEOUT_STYLE=menu
GRUB_THEME="/boot/grub/themes/monochrome/theme.txt"
GRUB_TERMINAL_OUTPUT="gfxterm"
GRUB_GFXMODE=1920x1080,auto
# The theme provides desktop-image; do not also draw the old splash.
GRUB_BACKGROUND=""
EOF

# There are two Windows entries (40_custom and 45_eos_windows). Keep the
# "Windows 11" entry from 40_custom and disable the duplicate.
if [ -x /etc/grub.d/45_eos_windows ]; then
    chmod -x /etc/grub.d/45_eos_windows
    echo "Disabled duplicate Windows entry: /etc/grub.d/45_eos_windows"
fi

# 31_efi_bootnext lists every firmware boot option (network, HTTPs, and a
# second Windows entry). The desktop only needs Linux + Windows + firmware.
if [ -x /etc/grub.d/31_efi_bootnext ]; then
    chmod -x /etc/grub.d/31_efi_bootnext
    echo "Disabled firmware BootNext clutter: /etc/grub.d/31_efi_bootnext"
fi

echo "Regenerating /boot/grub/grub.cfg ..."
grub-mkconfig -o /boot/grub/grub.cfg

echo
echo "Done. Boot menu: 10s timeout, monochrome centered theme."
echo "Verify entries: sudo grep -E '^menuentry|^submenu' /boot/grub/grub.cfg"
