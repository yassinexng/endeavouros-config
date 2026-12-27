## MILESTONE 6 — Control Center and Notifications

1. **Toggle grid.** 4 columns, 12px gap, 56×56 cells. Active plate cyan at 18%. Inactive `#222228`. Cross-fade 140ms.

2. **Sliders.** No shimmer. Ticks. Thumb expands 2px on hover.

3. **Power profile switcher.** 3 segments. Active cyan plate.

4. **Notifications.** Grouped. Collapse 160ms. Headers pin while scrolling.

5. **Cards.** Enter slide+fade 180ms. Exit 140ms.

6. **No infinite loops.** Grep `loops: Animation.Infinite` in these files, remove every hit.

7. **Scroll performance.** `cacheBuffer`, `Loader { asynchronous: true }`. No nested `Repeater` over 20 items.

**Commit:** `feat(hud): refine control center and notification stillness.`

Report per the required format.

---

## MILESTONE 7 — Ambience and Continuity

1. **Wallpaper cross-fade.** Two `Image` layers, opacity only, 600ms. Verify the rotation timer calls the correct helper (repair if broken).

2. **Bar edge gradient.** Static 1px cyan→violet. No animation. No `ShaderEffect`.

3. **`FocusRing.qml`.** 2px `#be95ff`, in/out 120ms. Respects reduce motion.

4. **`HoverBehavior.qml`.** Icon hover: scale 1.04, translate -1px, 120ms. Plate-only hover for neutral icons.

5. **Popup dismiss continuity.** 120ms cyan plate glow on the source icon. Skip if reduce motion.

6. **`TweenedNumber.qml`.** Tween over 200ms when change < 10%, snap otherwise.

7. **Workspace switch micro-shift.** 1px left and back over 180ms. Skip if reduce motion.

8. **Hyprland curve alignment.** Verify curves match `Motion.expressiveCurve`, converted to Hyprland units (first four numbers only).

**Commit:** `feat(hud): ambience, focus, and continuity polish.`

Report per the required format.

---

## MILESTONE 8 — Hyprland Integration

**All Hyprland animation, border, gap, dim, shadow and curve changes live here.** Milestone 1B limited itself to tokens, generator, role mapping, palette pinning, and the loader.

1. **Lua cleanup.** Group every `hl.layer_rule` for `^quickshell:.*`. Comment block lists every namespace.

2. **Layer rule harmonization.** Real key names per M0. No invented keys.

3. **Fullscreen.** Verify default behavior first. Build nothing if the bar already hides. Do not set `exclusiveZone` to 0 at runtime.

4. **Keybinds.** Verify every shell keybind uses `qs -c inkit ipc call <target> toggle` using the M0 IPC list. Migrate `exec` to `ipc call` where needed. Do not invent chords.

5. **Multi-monitor.** Bar only on primary. No bar on headless output.

6. **Window rules.** Floating windows: violet border color — only if M0 confirmed `border_color`, **and quote the wiki line you relied on**. `dim_inactive` with `dim_strength` at most 0.1 — **quote the wiki line**.

7. **Borders, gaps, decoration from tokens.** `general.col.active_border` cyan→violet, `inactive_border` `#6f6f6f` low alpha, `decoration.rounding` 16, `general.gaps_out` four-sided table, `decoration.shadow` color from `#161616`. **For every key, quote the wiki line and the exact Lua call form copied from the existing file. Never use colon syntax.**

8. **Curves.** Window animation curves converted from `Motion.expressiveCurve` — first four numbers only. **Hyprland's time unit is 100ms, so 160ms = 1.6.**

9. **Workspace slide direction.** The workspaces animation entry currently has `style = "fade"`. **Change it to `style = "slidevert"`** on that existing entry. Verify the style name on `wiki.hypr.land` and quote the line. `hyprctl getoption` does not cover animations — use `hyprctl animations` to list them.

10. **Events.** Quickshell reacts to Hyprland events for urgent-window pill tint and active-workspace updates. No polling.

11. **Animation ownership.** Document in `DESIGN.md`.

**Commit:** `feat(hud): deep Hyprland integration with events, borders, and workspace slide.`

Report per the required format.

---

## MILESTONE 9 — Motion Polish and Micro-Interactions

1. **Cursor glow.** Hover on the bar only.

2. **Notification arrival choreography.** 60ms sequence, max 4 in flight.

3. **Media contour ripple.** Once per track change.

4. **Battery charge shimmer.** Hover only.

5. **Workspace micro-shake.** ±0.5px, 60ms. Skip if reduce motion.

6. **Number roll.** 160ms vertical. Killable.

7. **Popup open ring.** 240ms expanding cyan ring. Killable.

8. **ASCII hover refinement.** Extend the M3 ASCII hover with a second frame set for active state, using one finite `NumberAnimation`, never `Animation.Infinite`, never a `Timer`.

**Allowed infinite loops:** media contour shimmer (playing only), volume popup shimmer (open only), battery charge shimmer (hovered only). **Plus the low-battery 60s Timer from M3.** No popup shadow breathing.

**Commit:** `feat(hud): motion polish and micro-interaction refinement.`

Report per the required format.

---

## MILESTONE 10 — Final Audit, Cleanup, Documentation

1. **CPU audit.** `cpu_idle.sh` × 3, median. If median > baseline + 0.3%: disable `shimmer`, then `glow`, in that order. Re-measure and report.

2. **Dead code cleanup.** Remove unused `Behavior`, `Timer`, `Connections`. Remove duplicated hex literals. Remove per-frame `Canvas.onPaint`. Log removals.

3. **Reduce motion audit.** Config and env per M1A's finding. Every animation instant, glow off, blur off. `Effects.describe()` all false.

4. **Resolution test.** 1920×1080 plus one headless output if safe. Otherwise code review of anchors.

5. **Final visual pass.** Idle, hover, active, open for every surface. Summary grid.

6. **Git hygiene.** `.gitignore` covers caches and generated files except `hud-tokens.lua`, which is committed. Ignore `hyprland.lua.bak.*`. Check for secrets: `grep -rn "password\|token\|secret" --include="*.qml" --include="*.lua" --include="*.json"`.

7. **Rollback script.** `scripts/rollback.sh` uses `git revert` or tags. Test in a disposable copy.

8. **Documentation.** `DESIGN.md` finalized. `CHANGELOG.md` lists all commits. `MAINTAINING.md` covers perf harness, `PopupShell.qml`, `Effects.qml`, token pipeline, regression definition, and the bar survival check.

9. **Check commands.** `~/ui-evidence/check-commands.md` lists one shell command per milestone.

**Commit:** `chore(hud): final CPU audit, cleanup, and design documentation.`

Report per the required format.

---

## OUTPUT FORMAT

- **Apply changes directly to files.**
- Commit once per milestone per repo. Tag each: `milestone-0`, `milestone-1a`, etc.
- **Milestone report — this is the entire report.** Files changed; commands run with paths of saved output; CPU median vs baseline; items skipped with reasons; manual checks for the human. Nothing else.
- **Stop after each run.** Chat is for the milestone summary only. Evidence lives in `~/ui-evidence/`.
- Manual checks per milestone in `~/ui-evidence/manual-checks.md`. One check command per milestone in `~/ui-evidence/check-commands.md`.

---

## GUARDRAILS

- Icons stay one neutral gray. State on the plate. No exceptions.
- Dock flush right, measured width.
- No new colors beyond the allowed list, the alpha scale, and **exactly three derived surface steps** computed by mixing `#2a2a2a` and `#161616` (listed in `tokens.json`).
- No new spacing values; component sizes are multiples of 4 except hairlines (1px), dots (3px), and the popup arrow (8px).
- No new radii beyond 8, 12, 16.
- No new fonts. `material symbols` must be variable for `opsz`/`wght`/`FILL`.
- No `ShaderEffect` unless `qsb` exists.
- No runtime layer rule modification.
- No `--no-animations` flag. Use `HUD_REDUCE_MOTION` env via `hl.env` **only if M0 confirmed `qs` is launched by Hyprland**; otherwise the config key is the only runtime toggle.
- No GPU measurement. CPU median of 3 runs, ignore deltas under 0.3%.
- No touching Proton, DNS, HomeNet, Syncthing, camera-toggle-hw, SDDM, `/etc/`.
- No executing power, network, or radio actions. Read-only diagnostics only.
- No new dependencies without listing them first (`jq` if missing).
- No lyrics fetcher unless one already exists.
- Every effect killable.
- **Existing code routes through `Appearance.animation.*`. `Effects.duration` is only for new code.**
- If a milestone risks the CPU budget, drop the effect, not the milestone.
- `qmllint -I` no new warnings.
- **Bar survival check after every QML save: wait for hot reload, confirm `quickshell:verticalBar` appears in `hyprctl layers`. If not, restore backup immediately.**
- Rollback uses `git revert` or tags.
- Popup animation owned by Quickshell. Hyprland owns windows, workspaces, borders, blur.
- Only three infinite loops plus the low-battery 60s Timer. No popup shadow breathing.
- Hyprland Lua uses the call forms already in `hyprland.lua`. No colon syntax.
- `hud-tokens.lua` returns a Lua table, loaded inside `pcall` with hardcoded fallbacks, and is committed to git.
- The generator must output the **exact color format each existing call already uses** — never mix `rgba(...)` strings and `0x...` integers.
- **For every Hyprland key taken from the wiki, quote the wiki line and the exact Lua call form copied from the existing file.**
</USER_REQUEST>
<ADDITIONAL_METADATA>
The current local time is: 2026-10-15T10:04:59Z.
</ADDITIONAL_METADATA>
