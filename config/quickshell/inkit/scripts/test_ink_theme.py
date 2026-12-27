"""Run the HUD generator and the actual QML palette in a disposable home."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


REPO = Path(__file__).resolve().parents[1]
PROBE = '''
import QtQuick
import Quickshell
import "modules/common"

ShellRoot {
    function check(ok: bool, message: string): void {
        if (!ok) throw new Error(message)
    }
    function luminance(c: color): real {
        return [c.r, c.g, c.b].map(v => v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4)
            .reduce((sum, v, i) => sum + v * [0.2126, 0.7152, 0.0722][i], 0)
    }
    function contrast(a: color, b: color): real {
        const x = luminance(a), y = luminance(b)
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
    }
    function checkContrast(): void {
        const t = HudTokens
        for (const surface of [t.roleBackground, t.roleSurface, t.roleRaised, t.roleFloating])
            check(contrast(t.roleText, surface) >= 4.5, "text contrast")
        for (const tint of [t.accent, t.roleFocus, t.roleDestructive]) {
            check(contrast(tint, t.roleFloating) >= 3, "slider contrast")
            check(contrast(tint, t.roleSurface) >= 4.5, "mixer readout contrast")
        }
    }
    Component.onCompleted: {
        try {
            const t = HudTokens
            t.wallTint = "#00ffff"
            t.musicTint = "#ffff00"
            check(t.themeMode === "dynamic" && t.dominant === t.wallTint, "default wallpaper")
            checkContrast()
            t.musicActive = true
            check(t.dominant === t.musicTint, "playing album")
            checkContrast()
            check(t.setThemeMode("fixed") && t.accent === BaseTokens.colCyan &&
                  t.roleSurface === BaseTokens.surfaceStep1, "fixed while playing")
            checkContrast()
            t.musicActive = false
            t.wallTint = "#ff00ff"
            check(t.accent === BaseTokens.colCyan, "fixed after pause and wallpaper update")
            check(!t.setThemeMode("invalid") && t.themeMode === "fixed", "invalid switch")
            check(t.setThemeMode("dynamic") && t.dominant === t.wallTint, "dynamic after pause")
            t.musicActive = true
            t.albumSync = false
            check(t.dominant === t.wallTint, "album tint disabled")
            t.albumSync = true
            check(t.setThemeMode("wallpaper") && t.dominant === t.wallTint, "wallpaper while playing")
            checkContrast()
            check(t.setThemeMode("fixed") && t.setThemeMode("dynamic") &&
                  t.dominant === t.musicTint, "restore album after rapid switching")
            console.log("BATCH03 PASS")
        } catch (error) {
            console.error(error)
        }
        Qt.callLater(() => Qt.quit())
    }
}
'''


def main(hud: Path) -> None:
    qs = shutil.which(os.environ.get("INK_TEST_QS", "quickshell.bin")) or shutil.which("qs")
    if not qs:
        raise SystemExit("qs is required")
    with tempfile.TemporaryDirectory(prefix="theme-", dir="/tmp/inkshell-test") as directory:
        home = Path(directory)
        config, state, cache = home / ".config", home / ".local/state", home / ".cache"
        runtime = home / "runtime"
        runtime.mkdir(mode=0o700)
        env = dict(os.environ, HOME=str(home), XDG_CONFIG_HOME=str(config), XDG_STATE_HOME=str(state),
                   XDG_CACHE_HOME=str(cache), XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
                   DBUS_SESSION_BUS_ADDRESS=f"unix:path={runtime}/no-bus")
        for key in ("DISPLAY", "WAYLAND_DISPLAY", "WAYLAND_SOCKET", "HYPRLAND_INSTANCE_SIGNATURE"):
            env.pop(key, None)
        # A local qs wrapper can prepend a QML path based on HOME.
        env["QML_IMPORT_PATH"] = f"{Path.home()}/.local/lib/qt6/qml:{env.get('QML_IMPORT_PATH', '')}"
        install = config / "hud"
        (install / "scripts").mkdir(parents=True)
        for name in ("generate.sh", "parity.sh"):
            shutil.copy2(hud / "scripts" / name, install / "scripts" / name)
        shutil.copy2(hud / "tokens.json", install / "tokens.json")
        shell = config / "quickshell/inkit"
        common = shell / "modules/common"
        common.mkdir(parents=True)
        runtime_tokens = (REPO / "modules/common/HudTokens.qml").read_bytes()
        (common / "HudTokens.qml").write_bytes(runtime_tokens)
        shutil.copy2(REPO / "modules/common/InkPlacement.js", common)
        lock = config / "hypr/hyprlock/colors.conf"
        lock.parent.mkdir(parents=True)
        wallpaper_line = "$background_image = /fixture/wallpaper.png"
        lock.write_text(wallpaper_line + "\n")
        subprocess.run(["bash", str(install / "scripts/generate.sh")], env=env, check=True, timeout=10)
        if (common / "HudTokens.qml").read_bytes() != runtime_tokens:
            raise SystemExit("Regeneration changed runtime theme bindings")
        palette = json.loads((install / "tokens.json").read_text())["palette"]
        expected = {wallpaper_line, f"$text_color = rgba({palette['text'][1:]}FF)"}
        if not expected.issubset(lock.read_text().splitlines()):
            raise SystemExit("Hyprlock regeneration lost its text token or wallpaper")
        (shell / "shell.qml").write_text(PROBE)
        try:
            run = subprocess.run([qs, "-p", str(shell)], env=env, text=True,
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=15)
        except subprocess.TimeoutExpired as error:
            raise SystemExit(f"Theme probe timed out: {error.stdout!r}") from None
        print(run.stdout, end="")
        if run.returncode or "BATCH03 PASS" not in run.stdout:
            raise SystemExit("Theme probe failed")


if __name__ == "__main__":
    main(Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path.home() / ".config/hud")
