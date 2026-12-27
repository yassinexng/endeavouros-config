# Ink — a Hyprland desktop that recolors itself around your wallpaper

**Hyprland + Quickshell.** A slim workspace rail keeps controls close; the clock, tasks, media player and system monitor live on the wallpaper. Pick an image for the whole desktop, or let the album cover choose one.

[Install Ink](#install) · [Screenshots](#screenshots) · [Features](#features) · [Shortcuts](#shortcuts) · [Customize](#customize)

![A blue moon reflected behind a row of torii gates, with Ink’s workspace rail, clock, tasks, player and live stats](screenshots/moon.webp)

- **Super+W** — search Wallhaven by color, preview a landscape and keep it locally.
- **Tap Super** — fly out to your workspaces. Hover a stack to pick one window.
- **Super+,** — move the rail to any edge and tune the gaps, corners and borders live in Studio.
- **Super+R** — resize by a few pixels or jump straight to half a screen.
- **Super+T** — add a task to a Markdown list right on the wallpaper.
- **[One-command setup](#install)** — clone, run `./initiate.sh`, log into Hyprland.

## Screenshots

![Red light on a mountain lake, with the rail, music player and process list tinted burgundy](screenshots/red.webp)

<details>
<summary><strong>Wallpaper picker</strong> · Super+W</summary>

Browse local files or search Wallhaven. **Similar tones** finds images in the same palette as the selected one. **Match desktop** starts from your current wallpaper color.

![Local Ink folder in the wallpaper picker, with a grid of landscapes, a highlighted cabin and a Wallhaven shortcut](screenshots/wallpapers.webp)

</details>

<details>
<summary><strong>Album wallpaper</strong> · Media Player</summary>

Open the media player from the rail and turn on **Album wallpaper**. While music plays, Ink samples the cover art, tints the shell and picks the closest color match from your wallpaper collection.

**Same track, two looks:** *Terminal Lucidity* with sync **off** on the left (red mountains) and **on** on the right (a starry night).

![Side-by-side Spotify panels playing Terminal Lucidity. The Album wallpaper toggle is off against red mountains and on against a dark, starry sky.](screenshots/album-toggle.webp)

</details>

<details>
<summary><strong>Inkit Studio</strong> · Super+,</summary>

![Studio with Auto selected, Mission Control enabled, the rail on the left and controls for placement, search and motion](screenshots/studio.webp)

![Animated tour of the moonlit desktop, wallpaper browser and Studio preferences](screenshots/inkit.webp)

</details>

## Features

### Wallpaper, color and music

- **Adaptive color.** Ink samples the most frequent color in the active image, including per-workspace overrides. Choose a fixed palette, wallpaper color or a dynamic accent that follows the song.
- **Album wallpaper.** Ink looks past near-black cover backgrounds and matches local `.jpg` and `.png` files in `Pictures/Ink` and `Pictures/Wallpapers`. Pause to return to the wallpaper’s colors. The chosen wallpaper stays in place.
- **Window borders.** The focused window gets the full accent; other windows get a quieter version. Turn off **Borders follow the music** to keep them tied to the wallpaper.
- **Now playing.** Click the rail cover for the player, right-click to pause or resume, middle-click to skip, or scroll for volume. Expand the desktop player, pin it across tracks or switch MPRIS players.

<details>
<summary>Local files, Wallhaven, lyrics and cover privacy</summary>

- **Picker:** small previews are made once in the background, so large folders open quickly. Use arrows and Enter, `/` to filter, Ctrl+L for the path, Alt+Up for the parent folder and Alt+Left/Right for history. Ctrl+V accepts a copied file URL. Mark favorites, pick at random or use the system file dialog.
- **Wallhaven:** paged search and previews, general category, SFW, 16:9, 1080p or higher. **Save & apply** writes a JPEG to `Pictures/Ink`. No API key needed. Super+Shift+W cycles that folder’s JPEGs.
- **Backgrounds:** set `background.workspaceWallpapers` in workspace order. Empty entries use the main image. Video wallpapers use `mpvpaper` and FFmpeg; the thumbnail supplies the palette.
- **Playback:** seek, shuffle, repeat and transport controls depend on the player. Open **Lyrics** for plain or timed lines. Click a timed line to seek. SongRec can identify music from the launcher.
- **Network:** lyric lookup sends track information to LRCLIB. Set `INK_OFFLINE=1` for cached lyrics only. Ink’s palette fetcher keeps up to 16 covers in `quickshell/ink-covers` under the XDG cache directory.
- Set `INK_REMOTE_ART=0` before Quickshell starts to disable that fetcher. Players and widgets may still load artwork URLs directly. Weather, lyrics and Wallhaven have separate network access.

</details>

### Workspaces and windows

- **Mission Control (Stage):** tap and release Super. Pick a workspace or hover a stack for individual previews, app names and titles in recent-focus order. The badge counts the whole stack, even when it contains different apps.
- **Keyboard:** move with the arrows, press Enter to visit, use 1–9 or 0 to jump, or Escape to cancel. Scroll or use the dots to page through groups. Workspace transitions follow the rail’s axis.
- **Grid overview:** Super+Tab or Alt+Tab shows the workspace grid. Focus or close a window, or drag it to another workspace.
- **Tiling:** switch between dwindle and master, float, pseudo-tile, pin, or tuck windows into a special workspace. The scratchpad terminal has its own workspace. Ink centers common dialogs and supports terminal swallowing.
- **Resize:** drag a border or Super+right-drag from anywhere in the window. Use Super+Ctrl+arrows for a quick nudge, or [resize mode](#shortcuts) for fine, large and fractional steps.
- **Touchpad:** swipe horizontally with three fingers for workspaces, vertically for search, or up with four for the special workspace.
- **Displays:** Hyprland picks the preferred mode for newly connected monitors. A pointer helper centers the cursor in a newly opened active window if it’s outside the window.

### Rail and sidebars

The slim rail marks occupied workspaces. Click a number or roll the wheel to switch. Hover **Devices** to reveal camera, microphone and connection controls; click to keep them open.

<details>
<summary>Calendar, media, sound, Wi-Fi, Bluetooth, battery, devices, notifications and power</summary>

- **Clock → Calendar:** browse months and ISO week numbers. The **12h / 24h** button beside the time switches the rail, desktop and search clocks together. The sidebar calendar also marks events from a local iCalendar file or configured feed.
- **Music → Media Player:** artwork, progress, playback, lyrics and album matching. A separate media view is available with `qs -c inkit ipc call mediaControls toggle`.
- **Volume → Mixer:** select PipeWire output and microphone independently, mute either and expand **Applications** for individual streams. Scroll the sound or radio buttons for volume; middle-click for the mixer.
- **Gain:** 100% is 0 dB of software gain. **Allow >100%** permits up to 150% subject to protection settings. Extra gain can clip. Closing the panel resets permission, not volume. Use **100%** to bring it down. **Clarity / Bypass** needs a local speaker hook.
- **Wi-Fi:** scan, connect, update passwords, reconnect, disconnect or forget a network. See signal, address, rate and security. The Proton VPN control and login connector expect a NetworkManager profile named `proton`.
- **Bluetooth:** power, scan, pair, connect, disconnect, forget and see device battery levels when reported.
- **Battery & Power:** charge history, time remaining or time to full, wattage, health and Saver, Balanced or Performance profiles. Configure low-battery alerts and optional automatic suspend.
- **Devices → Connect:** see whether your phone and desktop are online or when they were last seen. Open the phone screen, a desktop terminal or its files, or pair a phone over USB, Wi-Fi, Tailscale or its hotspot. See [local requirements](#notes).
- **Notifications:** popups follow the rail edge. Type `>notifications` in search for grouped history, actions, Do Not Disturb and clear-all. **Power** opens the [session menu](#lock-and-session).

</details>

- **Right · Super+A or Super+N:** control center with media, notifications, calendar, to-do, Pomodoro and stopwatch. Edit quick toggles, switch between classic and Android-style layouts, or enable volume, mic and brightness sliders.
- **Left · `>left` or `>resources` in search:** pin or detach the system dashboard with CPU, memory, disk and shortcuts for a terminal, Btop and a snip. Optional tabs include translation, chat with a configured provider and anime image search.
- **On-screen displays:** see volume beside the rail, brightness near the bottom of the focused display and a brief Caps Lock label. Other indicators cover microphone, gamma, keyboard layout and power profile.

<details>
<summary>Quick controls, tray and alternate layouts</summary>

- Add sound, mic, Wi-Fi, Bluetooth, notifications, power profiles, idle inhibition, night light, anti-flash, light/dark mode, screen snipping, on-screen keyboard or game mode. Optional integrations include EasyEffects, Cloudflare WARP, Hyprpicker and SongRec.
- The alternate standard bar includes an active-window display, keyboard layout, tray with pinning and filtering, weather, resource popup with memory and swap, and mic, camera and sharing indicators. Enable the separate app dock if you want it.
- The optional `waffle` panel family has its own Start menu, task view, action center, notification center, screen snip and session controls. Ink uses `ii` by default.

</details>

### Search, tasks and messages

- **Launcher · Super+D or Super+Space:** fuzzy app search, app actions, calculator (`=`), shell commands (`$`) and web search (`?`). Use `/` for actions, including your own scripts. Try `/todo Buy coffee`.
- **Commands:** `>window` finds titles, `>workspace` finds workspaces and `>file` searches the top level of your account folder. `>signals` lists notification actions. `>dnd` toggles Do Not Disturb. Jump to a panel with `>wifi`, `>bluetooth`, `>battery`, `>calendar`, `>settings` or `>session`.
- **Clipboard and emoji:** search text and image history with `;`, copy or delete an entry, batch-paste with `/superpaste` or clear history with `/wipeclipboard`. Find emoji by name with `:`. The cheatsheet reads live Hyprland bindings and has a periodic table too.
- **Desktop:** a large clock, date, weather, uptime and kernel version sit above named Markdown task lists. Click to check off, double-click to edit, undo a deletion or reload after a failed save. Lists live in `Notes/today.md` and `Notes/Lists`. Optional local suggestions can use a Markdown attachment. Quick entry needs PyQt6.
- **Notepad:** the overlay autosaves notes and turns list items into copyable bullets. Super+Shift+N opens a separate LAN scratchpad in Brave when configured.
- **Inline reply:** on a supported live notification, choose **Reply**, type and press Enter or **Send**. Escape or **Cancel** discards the draft. The popup stays open as you type. Old history cannot send replies; use **Open chat** when offered.

<details>
<summary>WhatsApp Web reply · optional Brave extension</summary>

1. Open `brave://extensions`, enable **Developer mode**, select **Load unpacked** and choose [whatsapp-reply](whatsapp-reply/) by hand.
2. Reload WhatsApp Web, sign in and allow desktop notifications in both WhatsApp and Brave. Use Ink or another notification daemon with inline reply support.
3. Keep the original tab open. Click a notification to open the chat or choose **Reply**. Extension options control the dark look, reduced motion and desktop replies.

**Tested with simulated chats only. A Send click does not confirm delivery.** A reload, wrong chat, existing draft or nine-second timeout can block sending. **Not sent** keeps the text and gives the reason. Check the composer before retrying; identical names can’t distinguish people.

Some notifications need a unique visible chat row. Worker notifications can bypass the extension, and page changes can break replies. The extension saves settings only; desktop history may retain message text. See [setup, limitations and removal](whatsapp-reply/README.md).

</details>

### Capture, OCR and translation

- **Quick screenshot:** freeze the screen before selecting a region, window or full screen. The result goes to the clipboard as a PNG.
- **Region selector:** `qs -c inkit ipc call region screenshot` opens the shell snipper with target hints, rectangle or circle selection and optional Satty or Swappy annotation. Replace `screenshot` with `ocr` for local Tesseract text, `record` or `recordWithSound` for `wf-recorder`.
- **Translation:** the left sidebar translates typed text with `trans`. `qs -c inkit ipc call screenTranslator translate` overlays translations on the screen. **This uploads a screenshot to Google Cloud and requires a service account key.** The `region search` action also uploads the selection for Google Lens.

### Gaming, stats and privacy

- **Stats panel:** CPU, GPU, RAM, temperature, free disk space, network rates and a traffic graph. See top processes with PID and resource use. **End process** asks for confirmation and checks ownership, protected processes and start time. GPU and sensor data depend on hardware.
- **Overlay:** run `qs -c inkit ipc call overlay toggle` for movable, pinnable widgets: crosshair, MangoHud FPS limiter, floating reference image, recorder, resource graphs, mixer and notes. Pinned widgets can pass clicks through.
- **Privacy view:** locking, detected capture or **Presentation** hides grouped notification contents and suppresses new popups. History can still be saved. Before sharing, select Presentation and check what’s visible: detection can miss a capture, and desktop tasks and stats can remain on screen.

<details>
<summary>Scenes, game controls and background work</summary>

- **Auto** checks capture, power saver, the optional game layer, configured app and workspace matches, battery and playback, in that order. **Standard** keeps the normal layout. **Development** and **Music** name the workspace and playback contexts.
- **Focus** and **Gaming** quiet ordinary notifications. Critical messages remain eligible unless another rule blocks them. **Gaming**, **Presentation** and **Battery** slow background checks. Selecting these three manually also requests reduced motion.
- **Fullscreen, lock or a detected game layer** pause desktop stats sampling. The game layer hides the panel. Choosing Gaming alone slows checks but leaves the desktop sampler running.
- **Game mode** in quick settings requests a gapless layout without shadows, rounding, blur or animations and allows tearing. Hardware **G-Mode** is separate: its performance profile hides the rail and requests direct scanout, zero gaps and no blur or animations. Leaving it reloads Hyprland and reopens the rail.
- **Effects:** birds, stars, weather, moving artwork, card tilt and a spinning globe yield to activity, idle, low charge, fullscreen or recording. Some require an empty workspace, one display and a reporting battery. Workspace drift, mountain layers and the media ring have their own switches.

On the author’s laptop, background processes started by the shell fell from about 11 to about 0.6 per second. The shell idles near 1% CPU on that laptop.

</details>

### Lock and session

- **Lock:** blurred wallpaper, PAM password, optional fingerprint unlock, unread count and media controls. Hyprlock is an alternative. Hypridle can dim, lock, turn displays off and suspend, honoring D-Bus inhibitors.
- **Session:** Lock, Sleep, Logout, Shutdown and Reboot. **More** adds Task Manager, Hibernate, Suspend then hibernate and firmware reboot. Sleep states and firmware access depend on hardware and policy.
- **Warnings:** logout and firmware reboot require confirmation; shutdown and reboot follow your preference. Ink checks for package activity and growing `.part` or `.crdownload` files in Downloads. Preallocated files and downloads elsewhere can escape detection.

## Shortcuts

From [hyprland.lua](config/hypr/hyprland.lua#L273). **Super** is the Windows key. Either Super key works for Stage. `0` means workspace 10.

| Keys | Action |
|---|---|
| `Super` | Tap and release for Stage |
| `Super+Tab` / `Alt+Tab` | Workspace grid |
| `Super+D` / `Super+Space` | Launcher |
| `Super+A` / `Super+N` | Right sidebar |
| `Super+,` / `Super+/` | Studio / cheatsheet |
| `Super+W` / `Super+Shift+W` | Wallpaper picker / next Ink JPEG |
| `Super+Shift+D` | Toggle light/dark theme |
| `Super+Shift+V` / `Super+.` | Clipboard history / emoji picker |
| `Super+Q` / `Super+E` / `Super+B` | Alacritty / Dolphin / Brave |
| `Super+T` / `Super+Shift+N` | Quick task / LAN notepad |
| `Super+Shift+Return` | Scratchpad terminal |
| `Super+1…0` / `Super+Shift+1…0` | Visit workspace / move window there |
| `Super+WheelDown` / `Super+WheelUp` | Next / previous existing workspace |
| `Super+grave` / `Super+Shift+grave` | Toggle special workspace / move window there |
| `Super+arrows` | Focus in that direction |
| `Super+C` / `Super+V` / `Super+P` | Close / float / pseudo-tile |
| `Super+Shift+T` / `Super+Shift+L` | Pin window / switch layout |
| `Super+left-drag` / `Super+right-drag` | Move / resize |
| `Super+Ctrl+arrows` / `Super+R` | Resize one step / enter resize mode |
| `Super+Shift+G` | Enter look mode |
| `Super+S` / `Print` / `F10` | Copy a selected region |
| `Super+Shift+S` | Enter screenshot mode |
| `Super+Shift+P` / `Super+Shift+R` | Session menu / restart Quickshell |

<details>
<summary>Resize, look and screenshot modes</summary>

Release the opening chord, then use the keys below. The resize step starts at 10 px; change it in **Studio → Windows**.

| Mode | Keys | Action |
|---|---|---|
| Resize | `Left` / `Right` / `Up` / `Down` | Narrow / widen / shorten / lengthen |
| Resize | `H` / `L` / `K` / `J` | Same directions; hold to repeat |
| Resize | `Shift+arrows` / `Shift+HJKL` | Fine: quarter step, rounded to pixels |
| Resize | `Ctrl+arrows` / `Ctrl+HJKL` | Large: four steps |
| Resize | `1` / `2` / `3` | Target ⅓ / ½ / ⅔ of the monitor width |
| Resize | `E` | Equalize the split |
| Resize | `Return` / `Escape` | Leave resize mode |
| Look | `H` / `L` | Decrease / increase gaps |
| Look | `J` / `K` | Decrease / increase opacity |
| Look | `R` / `Escape` | Reset appearance / leave look mode |
| Screenshot | `R` / `W` / `S` | Region / active window / full screen |
| Screenshot | `Escape` | Leave screenshot mode |

</details>

<details>
<summary>Device, game, network and phone keys</summary>

| Keys | Action |
|---|---|
| `F4` / `XF86AudioPlay` / `XF86AudioPause` | Play or pause |
| `XF86AudioPrev` / `XF86AudioNext` | Previous / next track |
| `XF86AudioLowerVolume` / `XF86AudioRaiseVolume` / `XF86AudioMute` | Volume down / up / mute output |
| `Super+Shift+M` / `XF86AudioMicMute` | Toggle microphone mute |
| `Super+Shift+C` | Toggle camera hardware switch |
| `F5` / `Super+Alt+F10` / `XF86KbdLightOnOff` | Toggle keyboard backlight |
| `F6` / `XF86MonBrightnessDown` | Brightness down |
| `F7` / `XF86MonBrightnessUp` | Brightness up |
| `F8` / `XF86Display` | Toggle virtual display |
| `Super+F8` | Switch Balanced / Performance |
| `Super+F9` / `XF86PerformanceMode` | Toggle hardware G-Mode |
| `Super+G` | Game layer menu, bound only if `Documents/gamelayer.py` exists |
| `XF86Calculator` / `XF86Launch1` | Open `qalc` in Kitty |
| `Caps_Lock` | Refresh the Caps Lock indicator without consuming the key |
| `Super+F11` / `Super+F12` | Home network status / open home share |
| `Super+Alt+P` | Open, focus or toggle the phone workspace |
| `Super+Alt+V` / `Super+Alt+Shift+V` | Paste / share clipboard to phone |
| `Ctrl+V` / `Return` | Smart paste / chat Enter only in the focused real PhoneBridge mirror |

</details>

## Install

Use a regular desktop account with a systemd user session. **Back up your personal configuration first.** Setup replaces entire configuration directories and installs user commands, including `qs` and `spotify`. At login, Hyprland tries to mute the mic, switch off Bluetooth and disable the camera. The camera needs a hardware helper.

```bash
git clone https://github.com/yassinexng/endeavouros-config.git
cd endeavouros-config
./initiate.sh
```

Confirm the prompts. If you’re already in Hyprland, setup reloads it and restarts Quickshell. From GNOME or KDE, log out and select **Hyprland** at the login screen. Press **Super+W** to choose your first wallpaper.

**92 landscapes are included** and copied to `Pictures/Ink`. Add your own images or find more on Wallhaven.

- `./initiate.sh --dry-run` — preview package candidates without changes. Run this instead of the last line to look first.
- `./initiate.sh --no-packages` — reuse installed dependencies. Both options need Python 3.
- **Update:** run `git pull` and `./initiate.sh` again from the checkout.

<details>
<summary>Requirements, package managers and the Arch component selector</summary>

- Setup detects Arch derivatives, Ubuntu/Debian, Fedora and openSUSE. Package availability varies. Use `sudo` or `doas` for the package manager; don’t run the installer as root.
- The guided installer checks for Lua-capable [Hyprland](https://wiki.hypr.land/Getting-Started/Installation/) 0.55+ (tested on 0.57), `hyprctl`, [Quickshell](https://quickshell.org/docs/guide/install-setup/) with Qt 6, `systemctl`, `jq`, ImageMagick 7, Alacritty, Pillow and `psutil` for system Python. It validates the Lua config before replacing desktop files.
- Missing requirements? Install the listed tools for your release and rerun setup. Package installation happens **before** validation. Package detection doesn’t mean every distribution has been tested.
- **Arch:** `./install.sh` opens the component selector in a terminal. Without a terminal it **applies** saved or default choices. Use `./install.sh --list` for components, `./install.sh --check` for drift and `./install.sh --apply --preset minimal --dry-run` to preview the minimal selection. In the selector, press `d` to preview without changing files.
- Optional AUR packages need `yay` or `paru`. GRUB and SDDM themes are manual. The Spotify ad-block option is off by default. The Arch selector lists Spotify desktop launchers separately.

</details>

<details>
<summary>What gets replaced and how to roll back</summary>

The installer moves replaced targets into `.config-backups/dots_<timestamp>/`, preserving their relative paths. Keep the printed location. It seeds `.config/inkit/config.json` only if absent and skips existing wallpaper files.

- **Manual recovery:** log out of Hyprland, set aside the replacement files and move the saved files or directories back to their original relative locations. Review newly added files, enabled user units and packages separately. A failed run can leave partial changes; there’s no automatic rollback.
- **Settings only:** from `config/quickshell/inkit`, run `python3 scripts/ink_settings.py checkpoint` before editing. Use `python3 scripts/ink_settings.py undo` for the previous write or `python3 scripts/ink_settings.py restore` for the checkpoint.
- **Shell only, fresh profile:** from the repository root, `python3 config/quickshell/inkit/scripts/apply-arch.py --installer "$PWD" --dry-run` checks a committed revision and refuses an existing `ii` directory. Replace `--dry-run` with `--apply` to install. The matching `revert-arch.sh` archives only a marked deployment as `ii.removed` and preserves settings.

</details>

## Customize

Open **Inkit Studio** with **Super+,**. Choose **More settings** for fonts, language, time, screen corners, bar and dock, wallpaper, weather, save paths, search prefixes, notifications, lock and work-safety filters.

- **Windows:** set border width, rounding, inner and outer gaps, resize step and border grab area. Pick Calm, Normal or Fast animation speed, toggle **Borders follow the music**, or reset the section.
- **Sidebar & Mission Control:** choose left, top, right or bottom, undo the move or disable Stage on Super. Per-display `inkEdge` overrides win. Top and bottom use horizontal travel.
- **Rail controls:** move each button between three zones or turn it off. Add an extra Network shortcut, assign Bluetooth or the sidebar to right-click, inspect its source or undo the edit. Restore a hidden rail with Ctrl+R in Studio.
- **Search & motion:** show the wallpaper clock in search or reduce motion. **Sound:** preview Studio, Ink or Line sliders and toggle battery, Pomodoro and notification sounds separately.
- **Accessibility:** keyboard navigation, labeled controls, focus rings, adjustable fonts and cheatsheet sizes, night light and an anti-flash shader. Open the on-screen keyboard with `qs -c inkit ipc call osk toggle` (requires `ydotool`).

<details>
<summary>Live controls, themes and diagnostics</summary>

The `inkit` command covers the everyday jobs:

| Command | Effect |
| --- | --- |
| `inkit start` / `stop` / `restart` / `status` | Control the shell service |
| `inkit settings` | Open Studio |
| `inkit actions` | List everything the shell can be told to do |
| `inkit call search toggle` | Run one of those actions |

Upgrading from an older copy: the shell now lives in `~/.config/quickshell/inkit` and its settings in `~/.config/inkit`. The installer copies your old settings and leaves the old folders in place.

```bash
qs -c inkit ipc call inkFx palette
qs -c inkit ipc call inkFx theme wallpaper
qs -c inkit ipc call inkFx set flight false
qs -c inkit ipc call inkScene status
qs -c inkit ipc call inkStage status
qs -c inkit ipc call inkMotion status
python3 config/quickshell/inkit/scripts/ink_system.py doctor
```

- `inkFx theme` accepts `dynamic`, `wallpaper` or `fixed`. Set `flight` back to `true` for Stage flights. **Reduce motion** or `HUD_REDUCE_MOTION=1` shortens shell animations and disables decorative effects. Stage flights and Hyprland animations have separate controls.
- Matugen templates cover Alacritty, Kitty, GTK, Hyprlock, Fuzzel, Wofi and Micro. Ink JPEGs take a direct path that skips app exports. Apps may need a reload. The [shell scripts](config/quickshell/inkit/scripts/) include paired apply/revert tools for theme fragments and an opt-in AC idle performance hold.
- See the [portable theme](config/quickshell/inkit/examples/portable-theme.json), [Network module](config/quickshell/inkit/examples/connections-module.json) and [settings schema](config/quickshell/inkit/scripts/ink_schema.py). Use `INK_SESSION_ACTIONS=0` before starting a test shell to preview session actions.

</details>

## Structure

| Source | What it supplies |
|---|---|
| [initiate.sh](initiate.sh) · [install.sh](install.sh) · [tui](tui/) · [packages](packages/) | Guided setup, Arch selector, package lists and backup logic |
| [config/hypr](config/hypr/) | Live `hyprland.lua`, idle and lock settings, HUD tokens |
| [config/quickshell/inkit](config/quickshell/inkit/) | Shell, Studio, panel families, modules, services and scripts |
| [config/inkit](config/inkit/) | Initial visual settings |
| [HUD](config/hud/) · [Matugen](config/matugen/) · [fonts](fonts/) | Token generator, theme templates and Material Symbols Rounded (Apache-2.0) |
| [Alacritty](config/alacritty/) · [Kitty](config/kitty/) · [GTK 3](config/gtk-3.0/) · [GTK 4](config/gtk-4.0/) | Terminal and toolkit configuration |
| [bin](bin/) · [systemd](systemd/) | User commands, `qs` launcher, services and timers |
| [applications](applications/) · [Spicetify](config/spicetify/) · [WhatsApp Reply](whatsapp-reply/) | Spotify launchers, optional styling and extensions |

## Notes

- **Startup:** the launcher waits for Wayland, prefers a local `quickshell.bin`, then tries system Quickshell binaries. Setup enables Quickshell and an available Hypridle user service. Quickshell restarts on failure. The session includes keyring and Polkit integration, a welcome screen and checks for conflicting trays or notification daemons.
- **Stage:** previews depend on compositor capture. Fullscreen windows, special workspaces, recording, manual Presentation and open panels can block Stage. Close the panel or use the numbered workspace keys.
- **Privacy:** clipboard watchers collect text and images. Notification history can retain incoming content, but Ink doesn’t write reply drafts to it. Check the provider before sending notes or attachments. Keep keys, calendars and connection details out of Git.

<details>
<summary>Spotify theme and optional Spicetify ad-block helper</summary>

- The [marketplace stylesheet](config/spicetify/Themes/marketplace/user.css) adds navy panels, lavender highlights, compact rows and keyboard focus rings over ShadeX. Back up your CSS and apply this layer manually. The ad-block option doesn’t install the theme.
- Install Spotify separately. The [launcher](bin/spotify) focuses an existing window when opened without arguments, otherwise prefers Flatpak with a native fallback. Set `SPOTIFY_LOW_RESOURCE=0` to skip its resource flags.
- The Arch **Spotify** option copies Adblockify if missing, adds the ProductState patch file and enables a daily update timer. With the helper scripts installed, `spicetify-update-adblockify` stages extension and CLI updates. It expects the Spicetify CLI at `.spicetify/spicetify`. Copying the patch doesn’t enable it.
- The Flatpak launch hook skips deployment while Spotify runs. It targets a per-user x86-64 Flatpak install and needs **`spice-deploy`, a machine-local binary that isn’t bundled**. Check the launch log under `.local/state/spice-maint` if deployment fails.

</details>

<details>
<summary>Local hardware, phone and network requirements</summary>

- Camera and G-Mode need local `camera-toggle-hw` and `gmode-toggle` helpers. The keyboard light needs a writable backlight LED; override detection with `INK_KBD_LED_ROOT`. External monitor brightness uses DDC where supported.
- Set `INK_PHONE_IP`, `INK_DESKTOP_IP`, `INK_GATEWAY_IP` and `INK_PHONE_ADB` locally as needed. PhoneBridge requires its external daemon helpers, ADB and scrcpy. The clipboard keys need separate transfer scripts. The desktop terminal and SFTP actions require a configured SSH alias.
- Configure `PHONE_SERIAL_SHA256`, `PHONE_DEVICE` and `HOTSPOT_UUID` in the local bridge config. `INK_PHONE_SERIAL_SHA256` and `INK_HOTSPOT_UUID` override the corresponding values. Without a trusted serial hash the phone fails identity checks. **Use hotspot setup only with trusted clients**: it can enable legacy ADB on port 5555 until USB mode or restart.
- The virtual display needs a paired desktop and gateway. It binds WayVNC to loopback without VNC authentication and relies on a reverse SSH tunnel. Keep it local. `INK_PAIRING_DIR` locates pairing data, including the LAN notepad URL. `INK_SHARE_DIR` sets the share checked by network status; opening it needs the external `homenet-open-share` helper.

</details>

<details>
<summary>Optional services and repository privacy guard</summary>

- Setup copies user units for new files in Downloads and Documents, battery-aware blur and animations, a charger boost, song notices and wallpaper rotation. It doesn’t enable those watchers or the wallpaper timer by default.
- Shell update checks use Arch’s `checkupdates`. The standalone `ink_system.py count` also supports APT, DNF and Zypper. Inspect [free-system-resources](bin/free-system-resources) before using it: cleanup can empty Trash, purge caches and prune stopped Docker containers and dangling images.
- In a Git checkout the systemd setup step sets the repository’s hooks path to `.githooks`. [Privacy guard](bin/ink-privacy-guard) scans staged content before commit and the tree before push. Keep your own denylist at `ink/privacy-denylist.txt` under the XDG config directory. These checks can miss sensitive data.

</details>

## Credits

Licensed under [GPL-3.0](LICENSE), the license of the dotfiles Inkit builds on.

Inkit builds on [end-4's illogical-impulse dotfiles](https://github.com/end-4/dots-hyprland), [Quickshell](https://quickshell.org/) and [Hyprland](https://hypr.land/). Inkit's design work includes the rail and workspace flights, desktop task and media layout, adaptive palette, sound controls and Studio. The `ii` name and IPC paths are retained for compatibility. See the upstream repositories and bundled license notices for the terms that apply to their code and assets.
