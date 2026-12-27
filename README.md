# Inkit — a Hyprland desktop that recolors itself around your wallpaper

![Inkit desktop, wallpaper browser and Studio](screenshots/inkit.webp)

Press **Super** to see your workspaces, **Super+D** to search and **Super+,** to open Studio. Move the rail to any edge, choose a sound control style or switch to a quieter scene. Studio saves these preferences under `illogical-impulse` so existing setups keep their settings.

The preview combines repository screenshots with a fresh Studio capture. [View Studio at full size](screenshots/studio.webp).

## Move the sidebar and Mission Control

1. Press **Super+,** and open **Studio → Desktop → Sidebar & Mission Control**.
2. Choose **Left**, **Top**, **Right** or **Bottom**. This activates the Inkit rail and saves the edge. Top and bottom use a horizontal layout. Per-display `inkEdge` overrides take priority.
3. Tap **Super** to open Mission Control from that edge. Use **Undo position** to restore the previous edge and bar mode. If the rail is hidden, use **Restore rail** or **Ctrl+R** in Studio.

This moves the workspace rail and overview together. The utility sidebars still have their own shortcuts. The configuration key `bar.vertical` selects the Inkit rail even at the top or bottom; `bar.inkEdge` controls its position.

### What's new in Inkit

| Area | What to try |
| --- | --- |
| Studio | Add or remove the Network shortcut, move it between the center and end, change its right-click action, inspect its source and undo a rail edit. Toggle reduced motion, the search clock and sound events. |
| Scenes | Choose Auto, Standard, Development, Gaming, Music, Focus, Presentation or Battery. Gaming pauses telemetry, Presentation hides notification content, and Battery reduces background work. Inspect the current decision with `qs -c ii ipc call inkScene status`. |
| Search and notifications | Press **Super+D** and type `>` for commands. Filter with `>window`, `>workspace`, `>file` or `>signals`; use `>dnd` for quiet mode. Recording and presentation modes hide notification details. |
| Sound | Choose Ink, Line or Studio sliders. See percent and software gain in dB, switch inputs and outputs, adjust application streams and optionally allow up to 150% output subject to protection settings. Extra gain can clip. Speaker processing requires a local hook. |
| Desktop and music | Manage named task lists and edit tasks in place. Select the cover to expand the player under the tasks, pin it through track changes, seek, cycle players or follow timed lyrics when available. |
| Devices | Start with **Set up**. Connected phone and desktop controls appear only when the corresponding provider reports a connection. Local pairing and desktop helpers are optional. |
| Quick feedback | Volume appears beside the rail, brightness near the bottom center and Caps Lock in a compact indicator. Opening another rail panel dismisses Session. |
| Session | Use the labeled power controls or **More** for advanced actions. The download warning looks for growing browser partial files, not stale files or unrelated commands. |
| Themes and wallpaper | Use the wallpaper preview, shared color roles and optional theme adapters. The scripts under `config/quickshell/ii/scripts/` include paired apply and revert tools for theme exports and the opt-in AC policy. |
| Portability | The host diagnostic checks available tools and services. Optional update counts use Arch `checkupdates`, APT, DNF or Zypper. Backend support does not imply a tested desktop install on every distribution. |

### Recovery

- **Settings:** From `config/quickshell/ii`, run `python3 scripts/ink_settings.py checkpoint` before experimenting. Use `python3 scripts/ink_settings.py undo` for the last settings write or `python3 scripts/ink_settings.py restore` for the checkpoint. Save a separate copy of existing personal configuration before upgrading.
- **Repository:** `rollback/inkit-a75500d` marks the pre-release tree. To inspect it without replacing local edits, run `git fetch origin --tags` and `git worktree add --detach ../inkit-previous rollback/inkit-a75500d`. To reverse this release on a shared branch, use `git revert <release-commit>` from a clean checkout.
- **Installed files:** Git rollback does not change the running desktop. Restore your saved settings and the previous shell files separately. The shell-only installer below targets a fresh profile.

### Try the shell safely

Run `python3 config/quickshell/ii/scripts/ink_system.py doctor` for host checks. For a shell-only dry run with a fresh profile, use `python3 config/quickshell/ii/scripts/apply-arch.py --installer "$PWD" --dry-run`. The installer uses a committed revision and refuses to replace an existing `ii` directory. `scripts/revert-arch.sh` inside the shell source archives a marked deployment as `ii.removed` and preserves settings.

For session-menu testing set `INK_SESSION_ACTIONS=0` before launching the test shell. Set `INK_OFFLINE=1` to restrict lyric lookup to the local cache. The download warning watches growing `.part` and `.crdownload` files in the configured download folder.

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
| Super | Mission Control |
| Super+, · Super+/ | Studio and shell settings · cheatsheet |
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

## Credits

Inkit builds on [end-4's illogical-impulse dotfiles](https://github.com/end-4/dots-hyprland), [Quickshell](https://quickshell.org/) and [Hyprland](https://hypr.land/). Inkit's design work includes the rail and workspace flights, desktop task and media layout, adaptive palette, sound controls and Studio. The `ii` name and IPC paths are retained for compatibility. See the upstream repositories and bundled license notices for the terms that apply to their code and assets.
