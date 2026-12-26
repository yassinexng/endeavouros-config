# Ethereal Cyberpunk HUD — Architecture & Design System

## 1. Vision & Core Philosophy
The Ethereal Cyberpunk HUD is an audit-first, token-driven hybrid desktop environment designed for Quickshell and Hyprland on 64-bit Linux hardware. It emphasizes mathematical visual rhythm, calm dark surfaces, restrained neon accents, zero visual clutter, and strict performance discipline.

---

## 2. Singleton Architecture

| Singleton | Path | Responsibility |
| :--- | :--- | :--- |
| `Appearance` | `modules/common/Appearance.qml` | Master visual parameters, Material 3 roles, typography styles, alpha scale, and animation helpers. |
| `Config` | `modules/common/Config.qml` | Read/write adapter for `~/.config/illogical-impulse/config.json`. Declares runtime switches. |
| `GlobalStates` | `GlobalStates.qml` | Desktop runtime state (popup toggles, fullscreen detection, super key state). |
| `Effects` | `services/Effects.qml` | Effect gating booleans (`glow`, `shimmer`, `bevel`, `blur`, `depthShadow`, `crossFade`, `numberTween`, `lyricsPanel`). |
| `Motion` | `modules/common/Motion.qml` | Motion primitives, nominal durations (`fast=120`, `normal=160`, `slow=220`), and bezier curves (`standard`, `expressive`, `spring`). |
| `Depth` | `modules/common/Depth.qml` | Bevel highlights and shadow parameters for tactile depth without gratuitous blur. |
| `Typo` | `modules/common/Typo.qml` | Standardized typography presets with tabular numerals (`label`, `value`, `time`, `title`, `mono`). |
| `HudTokens` | `modules/common/HudTokens.qml` | Generated QML design tokens synchronized with `~/.config/hud/tokens.json`. |

---

## 3. Reduce-Motion Plumbing
Accessibility and responsiveness are built into the motion pipeline:
- **Toggle Sources:**
  - `Config.options.appearance.reduceMotion` (primary runtime reactive toggle in `config.json`).
  - `HUD_REDUCE_MOTION=1` environment variable.
  - `--no-animations` CLI flag.
- **Plumbing:**
  - `Effects.duration(base)` returns `0` whenever reduce-motion is active.
  - `Appearance.animation.*` spatial durations evaluate to `0ms` via `Effects.duration(...)`.
  - Continuous loops (`shimmer`, `glow`, `crossFade`) automatically disengage.

---

## 4. Locked Palette & Alpha Scale

### Master Palette
- `background`: `#161616` (Oxocarbon dark base)
- `surface_high`: `#2a2a2a` (Surface highlight reference)
- `neutral`: `#c6c6c6` (Unfocused text, neutral icons)
- `text`: `#dde1e6` (Primary high-emphasis text)
- `muted`: `#6f6f6f` (Inactive / disabled glyphs)
- `cyan`: `#08bdba` (Primary accent: active, connected, charging)
- `violet`: `#be95ff` (Secondary accent: toggled, notifications)
- `pink`: `#ee5396` (Alert, battery low, mute, session)
- `blue`: `#82cfff` (Info, plugged-not-charging)
- `white`: `#ffffff` (Specular highlights)

### The Three Derived Surface Steps (Mixing `#2a2a2a` and `#161616`)
1. `surface_step_1`: `#1b1b1b` (25% mix) — Base cards and containers.
2. `surface_step_2`: `#202020` (50% mix) — Intermediate popup plates.
3. `surface_step_3`: `#252525` (75% mix) — Elevated cards and borders.

### Alpha Scale
- `alpha4`: `0.04` (Subtle top bevel highlight)
- `alpha8`: `0.08` (Bevel shadow)
- `alpha12`: `0.12` (Inactive card borders)
- `alpha18`: `0.18` (Active plate tint)
- `alpha25`: `0.25` (Subtle hover ripples)
- `alpha40`: `0.40` (Focus rings, secondary text)
- `alpha60`: `0.60` (Elevated backdrop wash)
- `alpha88`: `0.88` (Modal overlays)

---

## 5. Icon-Neutrality Rule
Icons remain neutral `#c6c6c6` (or `#6f6f6f` when disabled) at all times.
State (active, charging, connected, muted, streaming) and hover interaction live **exclusively on the backing plate** (`glowColor`, `plateBorderColor`, `plateColor`). No glyph recoloring except when an alert symbol takes over.

---

## 6. Performance Baseline (Milestone 1A)
Measured via `/proc/<pid>/stat` across three 60-second sampling runs at 165Hz:
- Run 1 (60s): Median `26.4928%`
- Run 2 (60s): Median `25.9945%`
- Run 3 (60s): Median `25.9905%`
- **Baseline Idle Median:** **`25.9945%` of one core**.

---

## 7. Objective Regression Definition
A change is defined as a regression if:
1. CPU median of 3 runs exceeds baseline by more than **0.3% of one core** (`> 26.2945%`).
2. Error count in `qs log -c ii` exceeds the **16 baseline error lines**.
3. Any new entry appears in `~/.cache/hypr-lua-errors.log` (baseline: 0).
4. `qmllint -I` produces any new warning beyond the 1 baseline warning.
5. The **Bar Survival Check** fails: `quickshell:verticalBar` disappears from `hyprctl layers`.

---

## 8. Bar Survival Check Protocol
After every QML modification:
1. Wait `0.5s` for hot reload.
2. Confirm `quickshell:verticalBar` is listed under `hyprctl layers`.
3. If absent, immediately restore the pre-edit backup or revert the commit.

---

## 9. Dock State Vocabulary & Backing Plate Tints
Every dock icon adheres to the Icon Neutrality Rule: glyphs remain `#c6c6c6` (or `#6f6f6f` when disabled). Interaction and runtime state are communicated exclusively through backing plate tints and glow accents:

| Element | Condition / State | Plate Tint | Glow Accent | Glyph Color |
| :--- | :--- | :--- | :--- | :--- |
| **vmon (Second Monitor)** | Active Streaming | `#08bdba` @ 18% alpha | `#08bdba` | `#c6c6c6` |
| | Home LAN Standby | `#be95ff` @ 18% alpha | `#be95ff` | `#c6c6c6` |
| | Off Home LAN | None (`transparent`) | `#6f6f6f` | `#6f6f6f` (Disabled) |
| **Camera Privacy** | Idle / Toggled | None / Tint on hover | `#08bdba` | `#c6c6c6` |
| **Microphone** | Muted | `#ee5396` @ 18% alpha | `#ee5396` | `#c6c6c6` |
| | Unmuted / Active | None (`transparent`) | `#08bdba` | `#c6c6c6` |
| **Dynamic Workspaces** | Active Workspace | Active pill `#08bdba` | `#08bdba` | `#161616` (on pill) |
| | Occupied Workspace | None | None | `#dde1e6` + 3px cyan dot |
| | Empty Workspace | None | None | `#6f6f6f` (no dot) |
| **Notification Bell** | Unread Notifications | `#08bdba` @ 18% alpha | `#08bdba` | `#c6c6c6` |
| | Panel Open / Toggled | `#be95ff` @ 18% alpha | `#be95ff` | `#c6c6c6` |
| | DND (Silent) | None (`transparent`) | None | `#c6c6c6` (slash overlay) |
| **Power / Session** | Session Open | `#ee5396` @ 18% alpha | `#ee5396` | `#c6c6c6` |
| **Control Center** | Sidebar Open | `#be95ff` @ 18% alpha | `#be95ff` | `#c6c6c6` |
| **Bluetooth** | Connected | `#08bdba` @ 18% alpha | `#08bdba` | `#c6c6c6` |
| | Disabled / Off | `#6f6f6f` @ 12% alpha | `#6f6f6f` | `#6f6f6f` (Disabled) |
| | Idle / Available | None (`transparent`) | `#be95ff` | `#c6c6c6` |
| **Volume Control** | Muted | `#ee5396` @ 18% alpha | `#ee5396` | `#c6c6c6` |
| | Active (0–100%) | None (`transparent`) | `#08bdba` | `#c6c6c6` |
| **Wi-Fi** | Connected | `#08bdba` @ 18% alpha | `#08bdba` | `#c6c6c6` |
| | Disabled / Radio Off | `#ee5396` @ 18% alpha | `#ee5396` | `#c6c6c6` |
| | Weak Signal (≤ 25%) | `#c6c6c6` @ 40% alpha | `#08bdba` | `#c6c6c6` |
| **Battery** | Charging | `#08bdba` @ 18% alpha | `#08bdba` | `#dde1e6` |
| | Plugged Not Charging | `#82cfff` @ 18% alpha | `#82cfff` | `#dde1e6` |
| | Low Battery (≤ 20%) | `#ee5396` @ 18% alpha | `#ee5396` | `#dde1e6` |

---

## 10. The Four Allowed Periodic Loops
To prevent background CPU regression while maintaining tactile feedback, only 4 continuous or recurring loops are permitted across the shell:
1. `DateTime` 1s clock tick timer (updates HH:MM and date string).
2. `vmon` 3s network/process status poll (`vmonPollTimer`).
3. MPRIS 250ms progress update timer (active *only* while audio playback state is `Playing`).
4. Battery Low 60s pulse `Timer`: A discrete 500ms pulse every 60 seconds that engages *only* when battery is $\le 20\%$ while discharging. Must be a `Timer`, never an infinite animation loop.

---

## 11. Single Source of Truth (Oxocarbon Locked)

- Canonical tokens: `~/.config/hud/tokens.json` (palette §4, derived surfaces, alpha scale, radii `[8,12,16]`, spacing scale, motion, 49 Material roles mapped from Oxocarbon).
- Generated outputs (never hand-edit): `modules/common/HudTokens.qml`, `~/.config/hypr/hud-tokens.lua`, `~/.local/state/quickshell/user/generated/colors.json` (pinned roles), `~/.config/hypr/hyprlock/colors.conf`. Regenerate with `~/.config/hud/scripts/generate.sh`; parity via `~/.config/hud/scripts/parity.sh`.
- The generator no longer reads matugen state colors. On wallpaper switch, `switchwall.sh` runs matugen first and `generate.sh` last, so the pinned Oxocarbon palette (shell, Hyprland borders, hyprlock) is re-enforced every time. Matugen still themes GTK/terminal/wofi/etc. — outside this shell's lock.
- Extended neutral steps in tokens: `dim #8d8d8d` (inactive glyphs, between muted and neutral), `text_high #f2f4f8` (titles), `black #000000`.
- Canonical radii (`HudTokens`): hairline 2, tiny 4, small 8, medium 12, large 16, xlarge 24, full 9999. `Appearance.rounding` and Hyprland window rounding (16) derive from these.
- Canonical spacing scale (`HudTokens.space*`): 0,1,2,4,5,6,8,10,12,16,20,24. Off-scale spacing literals were snapped to this scale; hairline `1` and micro-step `5` are scale steps.
- No hardcoded hex/rgba literals outside token definition files (`HudTokens.qml`, `Appearance.qml` m3 fallback, `hyprland.lua` fallback palette). Widgets use `HudTokens.*`, `ColorUtils.applyAlpha(..., HudTokens.alpha*)`, `Typo.*`, `Appearance.*`.
