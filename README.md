# Ink — a Hyprland desktop that recolors itself around your wallpaper

**Hyprland + Quickshell**, tuned for a calm, fast daily desktop. A slim workspace rail keeps controls close; the clock, tasks, media player and system monitor live on the wallpaper. Pick an image and the whole shell follows its dominant color.

![Moonlit torii wallpaper with the Ink desktop widgets](screenshots/moon.webp)

- **92 wallpapers** — 18 Ink prints plus a curated Wallhaven collection
- **Adaptive color** — rail, sidebar and cards derive from the active image's dominant hue
- **Wallhaven built in** — search, preview and apply online wallpapers with Super+W
- **Animated workspace flights** — windows glide between workspaces, with reduced-motion support
- **One-command setup** — clone, run `./initiate.sh`, log into Hyprland

## Screenshots

![Red mountain lake wallpaper with the sidebar tinted to match](screenshots/red.webp)

<details>
<summary><strong>Wallpaper picker</strong> · Super + W</summary>

Browse the local Ink collection or search Wallhaven. **Similar tones** finds images in the same palette as the selected one; **Match desktop** searches around your current sidebar color.

![Wallpaper picker showing the local Ink collection](screenshots/wallpapers.webp)

</details>

## Features

### Workspace & windows

- Vertical rail with workspaces 1–10, mouse-wheel switching and **Linux Mission Control** — an animated overview that flies between workspaces with live window previews
- Tiling with rounded corners, soft borders and blur; floating/scratchpad windows on demand
- Optional game layer (Super+G) when `~/Documents/gamelayer.py` is present

### Rail & popups

Everything opens from the rail, one tap away:

- **Calendar** with month view · **Media** with lyrics panel · **Volume mixer**
- **Wi-Fi** and **Bluetooth** panels with live network/device lists
- **Battery** history and drain estimate · **Notifications** center with grouped history
- **Devices** — phone connection status over USB/Wi-Fi/Tailscale (optional local config)
- **Resources** — CPU, GPU, memory, temperatures, disk and top processes

### Desktop widgets

- Large clock with date, weather and uptime
- **Tasks** checklist (Super+T) with quick-add; optional local AI suggestions
- Now-playing card with album art, seek and playback controls
- Live system monitor: CPU/GPU/RAM/temperature, network rate and top processes
- Privacy pill — microphone, camera and Bluetooth start muted/off by default

### Side panels

- **Left:** system dashboard, translator, AI chat (bring your own endpoint), GIF/anime search
- **Right:** calendar, to-do, pomodoro & stopwatch timers, quick settings and sliders, media widget, volume mixer, Wi-Fi/Bluetooth device lists, night light

### Wallpaper & color

- 92 bundled 16:9 landscapes in `~/Pictures/Ink`; per-workspace wallpapers supported
- Wallhaven search (public SFW general category, 1080p+) with palette matching; saved copies stay local
- The most frequent color of each image drives the rail, sidebars and cards; inspect it with `qs -c ii ipc call inkFx palette`
- While music plays, the accent follows the album cover instead (skipping near-black backgrounds), and the wallpaper itself swaps to the closest color match in your collection; both return to normal on pause. Toggle it in the media popup (**Album wallpaper**):

![Media popup with the Album wallpaper toggle switched on](screenshots/album-toggle.webp)
- Matugen templates recolor terminal, GTK and lock-screen themes from the same image

### System & everyday tools

- Clipboard history · launcher & app search · screenshots, region select and on-screen OCR translation
- On-screen display for volume, brightness and lock keys · lock screen with blur
- Session screen (lock, logout, reboot, shutdown) · Polkit agent · system tray
- Update checks, idle/lock timers, night light, power profiles and battery warnings
- Keyring integration and a first-run welcome screen

### Privacy & performance

- No device identifiers, addresses or credentials in this repo — phone/network specifics come from your local config or environment variables (below)
- **Privacy guard** (`bin/ink-privacy-guard`): git pre-commit/pre-push hooks scan for personal identifiers before anything is committed or pushed (your local denylist lives in `~/.config/ink/privacy-denylist.txt`, never committed)
- The rail, sidebar, desktop and theme share the active cover and playback clock. Remote covers are cached privately under `$XDG_CACHE_HOME/quickshell/ink-covers` (default `~/.cache`, up to 16 covers). Set `INK_REMOTE_ART=0` in the Quickshell environment before starting it for local covers only. This setting does not disable other online features such as lyrics, weather or Wallhaven.
- Reduced-motion mode flattens animations; background effects yield on battery and fullscreen

## Shortcuts

| Keys | Action |
|---|---|
| Super+Q / Super+E | Terminal / files |
| Super+D, Super+Space | Launcher |
| Super+B / Super+C / Super+V | Browser / close / float window |
| Super+T | Tasks |
| Super+A, Super+N | Right sidebar |
| Super+, · Super+/ | Shell settings · cheatsheet |
| Super+W · Super+Shift+W | Wallpaper picker · next wallpaper |
| Super+S, Print | Screenshot |
| Super+1…0 | Workspaces 1–10 |
| F8 / F9 | Power profile / game mode (hardware permitting) |

Full list: `config/hypr/hyprland.lua`.

## Quick start on a new computer

```bash
git clone https://github.com/<your-username>/endeavouros-config.git ~/endeavouros-config
cd ~/endeavouros-config
./initiate.sh
```

Run as your regular user and confirm the prompts. Replaced files are backed up to `~/.config-backups/`. From GNOME/KDE, log out and select **Hyprland** at the login screen.

- `./initiate.sh --dry-run` — preview without changes
- `./initiate.sh --no-packages` — reuse already-installed dependencies
- `./install.sh` — component selector (TUI) for Arch users

Package detection covers Arch derivatives, Ubuntu/Debian, Fedora and openSUSE. Requirements: systemd session, Lua-capable Hyprland (tested on 0.57), Quickshell with Qt 6, ImageMagick 7. If core packages are missing from your enabled repositories, setup stops before touching configs and lists what to install — see the [Hyprland installation guide](https://wiki.hypr.land/Getting-Started/Installation/) and [Quickshell downloads](https://quickshell.org/docs/guide/install-setup/). Update anytime with `git pull` and `./initiate.sh`.

## What's installed

| Component | Target |
|---|---|
| Native packages (missing only) | your distro's package manager |
| Hyprland config | `~/.config/hypr/` |
| Quickshell `ii` shell | `~/.config/quickshell/ii/` |
| Visual settings (seeded if absent) | `~/.config/illogical-impulse/config.json` |
| HUD tokens + generator | `~/.config/hud/` |
| Matugen templates | `~/.config/matugen/` |
| Terminal/GTK themes | `~/.config/{alacritty,kitty,gtk-3.0,gtk-4.0}/` |
| Helper scripts + `qs` launcher | `~/.local/bin/` |
| systemd user units | `~/.config/systemd/user/` |
| 92 wallpapers | `~/Pictures/Ink/` |
| Material Symbols font | `~/.local/share/fonts/` |

Optional and off by default: AUR packages (`packages/aur-optional.txt`), Spotify/Spicetify adblock, GRUB/SDDM themes (manual instructions only).

## Repository layout

```
endeavouros-config/
├── initiate.sh            # guided setup for any supported distro
├── install.sh             # component-selector TUI (Arch)
├── tui/                   # bootstrap + installer engine (stdlib only)
├── packages/              # per-distro dependency notes
├── config/
│   ├── hypr/              # hyprland.lua, hud tokens, hypridle/hyprlock
│   ├── quickshell/ii/     # shell.qml, panel families, modules, services
│   ├── hud/ · matugen/    # token pipeline and color templates
│   └── alacritty/ kitty/ gtk-3.0/ gtk-4.0/
├── bin/                   # launchers and helpers (qs, ink-*, noctalia-*)
├── systemd/               # user units (quickshell, idle, watchers)
├── screenshots/           # README images
├── fonts/                 # Material Symbols Rounded (Apache-2.0)
└── wallpapers/            # Ink prints + Wallhaven collection (see SOURCES.md)
```

## Configuration & privacy

**Local-only settings.** Visual preferences are seeded only when no config exists. Calendars, notes, keys and connection details always stay on your machine. For optional device features, set these in your local session environment or mesh config — never commit them:

- Phone: `INK_PHONE_IP`, `INK_DESKTOP_IP`, `INK_GATEWAY_IP`, `INK_PHONE_ADB`
- Trusted phone identity: `PHONE_SERIAL_SHA256`, `PHONE_DEVICE`, `HOTSPOT_UUID` in the local phone-bridge configuration (or `INK_PHONE_SERIAL_SHA256` / `INK_HOTSPOT_UUID`). Without them the phone is treated as untrusted and USB pairing is refused.
- Keyboard backlight root: `INK_KBD_LED_ROOT`

**Good to know**

- The launcher prefers a local `quickshell.bin`, then system `quickshell`/`qs`.
- The `spice-deploy` helper is a machine-local binary and is not bundled.
- `clientd` (media popup actions) is optional; absent actions simply no-op.
- Hardware helpers (camera/mic toggles, game mode, keyboard light) degrade gracefully without the hardware.
- `config/hypr/hyprland/colors.lua` is legacy reference only; the live config is `hyprland.lua`.
