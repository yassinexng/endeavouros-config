# HUD theme regeneration

Source of truth: `~/.config/hud/tokens.json`.

Palette source: Oxocarbon locked. `tokens.json` is authored (see `DESIGN.md` §4/§11 in Quickshell `ii`); the generator does NOT read matugen state colors.

Generator: `~/.config/hud/scripts/generate.sh` reads `tokens.json`, regenerates derived surfaces, and writes `tokens.json`, `~/.config/hypr/hud-tokens.lua`, the Quickshell `HudTokens.qml`, the pinned Material `colors.json`, and `~/.config/hypr/hyprlock/colors.conf`. Parity check: `~/.config/hud/scripts/parity.sh`.

Consumers:

| Template | Output |
|---|---|
| `~/.config/matugen/templates/alacritty/alacritty-theme.toml` | `~/.config/alacritty/colors.toml` |
| `~/.config/matugen/templates/kitty/kitty-theme.conf` | `~/.config/kitty/kitty-theme.conf` |
| `~/.config/matugen/templates/gtk-3.0/gtk.css` | `~/.config/gtk-3.0/gtk.css` |
| `~/.config/matugen/templates/gtk-4.0/gtk.css` | `~/.config/gtk-4.0/gtk.css` |
| `~/.config/matugen/templates/hyprland/hyprlock-colors.conf` | `~/.config/hypr/hyprlock/colors.conf` (overwritten by `generate.sh` with Oxocarbon after matugen) |
| `~/.config/matugen/templates/micro/matugen.micro` | `~/.config/micro/colorschemes/matugen.micro` |
| `~/.config/matugen/templates/fuzzel/fuzzel_theme.ini` | archived; fuzzel binary is not installed |
| `~/.config/matugen/templates/kde/color.txt` | KDE color source |
| `~/.config/matugen/templates/wofi/style.css` | `~/.config/wofi/style.css` |

Other consumers:

- `~/.config/hypr/hyprland.lua` imports `hud-tokens.lua`.
- Quickshell `ii` imports `HudTokens.qml`.
- SDDM still uses the archived Oxocarbon theme and needs sudo to replace.

Wallpaper change flow: update wallpaper -> Matugen -> `generate.sh` -> terminal/GTK/Hyprland/Quickshell/Wofi refresh. SDDM is not yet in that automatic flow.
