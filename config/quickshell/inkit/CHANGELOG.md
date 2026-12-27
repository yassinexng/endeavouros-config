# Changelog — Ethereal Cyberpunk HUD Modernization

All notable changes to the Ethereal Cyberpunk HUD across Hyprland and Quickshell are documented in this file.

## [Finalized] - 2026-12-27
### Added
- 12h / 24h switch in the calendar panel. The rail, desktop and search clocks follow it.
### Changed
- Inkit has its own name: `~/.config/quickshell/inkit`, `~/.config/inkit` and the `inkit` command. The installer copies settings from the old folder.
- Added the GPL-3.0 license used by end-4's dotfiles, which Inkit builds on.
### Fixed
- Connect to devices shows each device's real state and can always retry a disconnected phone.
- `>resources` in search opens the system dashboard again.
- The installer screen no longer fails once its log fills up. It scrolls, fits small terminals and previews without saving.
- A second deployment in the same run no longer replaces the user's own backup.
- The charger helper boosts once per plug-in instead of every 20 seconds on a full battery.
- Battery-aware visuals change only when the power state changes.
### Removed
- Unused bar, popup, depth and widget components, and leftover debug output.
### Performance
- The keyboard light is checked only while the sidebar is open.

## [Milestone 1B] - 2026-10-15
### Added
- Single source of truth token definition in `~/.config/hud/tokens.json`.
- Three derived surface steps (`#1b1b1b`, `#202020`, `#252525`) mixing `#2a2a2a` and `#161616`.
- Complete 53-role Material 3 color mapping in `~/ui-evidence/milestone-1b/role-map.md`.
- Token generator `scripts/tokens/generate.sh` generating `~/.config/hypr/hud-tokens.lua` and `modules/common/HudTokens.qml`.
- Token parity validation script `scripts/tokens/parity.sh`.
- Hyprland token loader in `~/.config/hypr/hyprland.lua` executing inside `pcall` with hardcoded fallbacks.
- Palette pinning in `switchwall.sh` to enforce HUD tokens after wallpaper switches.

## [Milestone 1A] - 2026-10-15
### Added
- `reduceMotion` runtime toggle in `~/.config/inkit/config.json` and `modules/common/Config.qml`.
- Extended `services/Effects.qml` with `glow`, `shimmer`, `bevel`, `blur`, `depthShadow`, `crossFade`, `numberTween`, `lyricsPanel`, `reduceMotion`, `duration(base)`, and `describe()`.
- Motion primitives in `modules/common/Motion.qml` (`fast`, `normal`, `slow`, `standardCurve`, `expressiveCurve`, `springCurve`).
- Depth components in `modules/common/` (`Depth.qml`, `DepthBevel.qml`, `DepthShadow.qml`, `DepthPlate.qml`).
- Typography presets in `modules/common/Typo.qml` (`label`, `value`, `time`, `title`, `mono`) with tabular numerals (`tnum: 1`).
- Alpha scale tokens (`alpha4` to `alpha88`) in `modules/common/Appearance.qml`.
- Hooked `reduceMotion` into `Appearance.animation.*` spatial durations.
- CPU-only performance harness (`scripts/perf/cpu_idle.sh`, `cpu_popup.sh`, `compare.sh`).
- Captured 3x 60s baseline CPU idle median: `25.9945%`.
- Master design documentation in `DESIGN.md`.

## [Milestone 0] - 2026-10-15
### Added
- Pre-modernization snapshot committed and tagged `baseline-<timestamp>` across `quickshell/inkit`, `hypr`, and `hud`.
- Comprehensive 23-item read-only audit saved to `~/ui-evidence/milestone-0/`.
- Verified error baselines, bar geometry (`54px`), IPC targets, font capabilities, and Hyprland options.
