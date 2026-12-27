#!/usr/bin/env python3
"""Hyprland + Quickshell dots: interactive setup TUI + headless installer.

Stdlib only (curses). Run `./install.sh` (opens this TUI on a TTY) or:
    python3 tui/setup.py                 # TUI (needs a TTY)
    python3 tui/setup.py --apply         # headless full apply
    python3 tui/setup.py --apply --preset minimal --dry-run
    python3 tui/setup.py --check         # drift / missing-package report
    python3 tui/setup.py --list          # list components + state
Choices persist to ~/.config/hypr-quickshell-dots/setup.conf
"""
import argparse
import configparser
import curses
import hashlib
import os
import re
import shutil
import subprocess
import sys
from datetime import datetime
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
HOME = Path(os.environ.get("HOME") or str(Path.home()))
CONF_DIR = HOME / ".config/hypr-quickshell-dots"
CONF_FILE = CONF_DIR / "setup.conf"
TS = datetime.now().strftime("%Y%m%d_%H%M%S")
BACKUP_DIR = HOME / ".config-backups" / f"dots_{TS}"

# component id -> (label, default_on, description)
COMPONENTS = [
    ("packages", "Arch packages (pacman, missing only)", True,
     "Install missing core packages from packages/pacman.txt"),
    ("aur", "Optional AUR packages (yay/paru)", False,
     "brave-bin, cursor theme, fonts (packages/aur-optional.txt)"),
    ("hypr", "Hyprland config -> ~/.config/hypr", True,
     "hyprland.lua, hud-tokens.lua, hypridle.conf, hyprlock"),
    ("quickshell", "Inkit shell -> ~/.config/quickshell/inkit", True,
     "Ink rail, sidebars and adaptive theme (INK_REMOTE_ART=0 for local covers only)"),
    ("waffle", "Waffle alt panel family (dormant)", True,
     "Optional Windows-style family; loads only if panelFamily=waffle"),
    ("hud", "HUD tokens -> ~/.config/hud + regenerate", True,
     "tokens.json pipeline; regenerates Lua/QML/hyprlock colors"),
    ("matugen", "Matugen templates -> ~/.config/matugen", True,
     "Wallpaper colour pipeline templates"),
    ("terminals", "Terminal/GTK configs (alacritty, kitty, gtk)", True,
     "alacritty.toml, kitty.conf, gtk-3.0/4.0 settings"),
    ("bins", "Helper scripts -> ~/.local/bin (+ qs symlink)", True,
     "quickshell launcher, noctalia-*, ink-*, phonectl, ink-tasks..."),
    ("systemd", "systemd user service (quickshell, hypridle)", True,
     "Portable %h unit + stability drop-in; enables services"),
    ("wallpapers", "Ink collection -> ~/Pictures/Ink", True,
     "Copied only if missing (never overwrites yours)"),
    ("desktop_entries", "Desktop entries (Spotify launcher)", True,
     "applications/*.desktop with __HOME__ resolved"),
    ("fonts", "Material Symbols font -> ~/.local/share/fonts", True,
     "Bundled fonts/MaterialSymbolsRounded.ttf"),
    ("spotify", "Spotify + Spicetify adblock (optional)", False,
     "adblockify + ProductState patch, daily auto-update timer"),
    ("grub_sddm", "GRUB/SDDM theme instructions (manual sudo)", False,
     "Prints commands; never runs sudo itself"),
]
DEFAULTS = {cid: on for cid, _l, on, _d in COMPONENTS}
PRESETS = {
    "full": dict(DEFAULTS),
    "minimal": {**{k: False for k in DEFAULTS},
                **{"hypr": True, "quickshell": True, "bins": True,
                   "systemd": True, "packages": True}},
}


def load_saved():
    sel = dict(DEFAULTS)
    if CONF_FILE.is_file():
        cp = configparser.ConfigParser()
        cp.read(CONF_FILE)
        for cid in sel:
            if cp.has_option("components", cid):
                sel[cid] = cp.getboolean("components", cid)
    return sel


def save_choices(sel):
    CONF_DIR.mkdir(parents=True, exist_ok=True)
    cp = configparser.ConfigParser()
    cp["components"] = {k: str(v).lower() for k, v in sel.items()}
    with open(CONF_FILE, "w") as f:
        cp.write(f)
    return CONF_FILE


def read_pkg_list(path):
    if not path.is_file():
        return []
    out = []
    for line in path.read_text().splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            out.append(line)
    return out


def pacman_names(flag):
    if not shutil.which('pacman'):
        return set()
    result = subprocess.run(['pacman', flag], capture_output=True, text=True)
    if result.returncode:
        raise SystemExit(f'pacman {flag} failed. Check the package databases and retry.')
    return set(result.stdout.splitlines())


def missing_packages(pkgs):
    installed = pacman_names('-Qq')
    return [p for p in pkgs if p not in installed]


def core_packages():
    pkgs = read_pkg_list(REPO / 'packages/pacman.txt')
    missing = missing_packages(pkgs)
    available = pacman_names('-Slq') if missing else set()
    return pkgs, missing, [p for p in missing if p in available]


def detect_distro():
    """(id, pretty_name) from /etc/os-release; Arch-based distros vary in
    repo contents (Manjaro/Garuda lag vanilla Arch), so the installer
    adapts per-package instead of assuming one transaction always works."""
    info = {}
    try:
        for line in Path("/etc/os-release").read_text().splitlines():
            if "=" in line:
                k, v = line.split("=", 1)
                info[k] = v.strip().strip('"')
    except OSError:
        pass
    return info.get("ID", "unknown"), info.get("PRETTY_NAME", info.get("ID", "unknown"))


DISTRO_ID, DISTRO_PRETTY = detect_distro()


def privilege_cmd():
    """sudo/doas prefix, [] when already root, None when unavailable."""
    if hasattr(os, "geteuid") and os.geteuid() == 0:
        return []
    for cand in ("sudo", "doas"):
        if shutil.which(cand):
            return [cand]
    return None


def binary_version(cmd):
    exe = shutil.which(cmd)
    if not exe:
        return None
    try:
        out = subprocess.run([exe, "--version"], capture_output=True,
                             text=True, timeout=10).stdout
    except (OSError, subprocess.SubprocessError):
        return None
    return out.strip().splitlines()[0] if out.strip() else None


class Ctx:
    def __init__(self, dry_run=False, log=None):
        self.dry = dry_run
        self.lines = []
        self._log = log or self.lines.append
        self.stdscr = None

    def log(self, msg=""):
        self._log(msg)

    def run(self, cmd, check=False):
        """Run external cmd; suspend curses if active."""
        self.log("+ " + " ".join(map(str, cmd)))
        if self.dry:
            self.log("  (dry-run, skipped)")
            return 0
        if self.stdscr is not None:
            curses.endwin()
            try:
                rc = subprocess.run([str(c) for c in cmd]).returncode
            finally:
                self.stdscr.refresh()
        else:
            rc = subprocess.run([str(c) for c in cmd]).returncode
        self.log(f"  -> rc={rc}")
        if check and rc != 0:
            raise RuntimeError(f"command failed ({rc}): {cmd}")
        return rc


def backup_path_for(target):
    rel = target.relative_to(HOME) if str(target).startswith(str(HOME)) \
        else Path(target.name)
    return BACKUP_DIR / rel


def back_up(ctx, dst):
    """Move dst into this run's backup. The first copy is the user's own, so a
    second deployment to the same place never replaces it."""
    if not (dst.exists() or dst.is_symlink()):
        return
    bak = backup_path_for(dst)
    if bak.exists() or bak.is_symlink():
        if dst.is_dir() and not dst.is_symlink():
            shutil.rmtree(dst)
        else:
            dst.unlink()
        return
    bak.parent.mkdir(parents=True, exist_ok=True)
    shutil.move(str(dst), str(bak))
    ctx.log(f"  backup: {dst} -> {bak}")


def deploy_dir(ctx, src, dst, subst_home=False):
    """Move existing dst to backup, then copy src->dst (or log in dry-run)."""
    if ctx.dry:
        ctx.log(f"  would deploy {src} -> {dst}")
        return
    back_up(ctx, dst)
    dst.mkdir(parents=True, exist_ok=True)
    for p in src.rglob("*"):
        if p.is_dir():
            continue
        rel = p.relative_to(src)
        if "__pycache__" in rel.parts or rel.name == "ink_output.txt":
            continue
        out = dst / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        if subst_home:
            try:
                text = p.read_text()
            except (UnicodeDecodeError, OSError):
                shutil.copy2(p, out)
            else:
                out.write_text(text.replace("__HOME__", str(HOME)))
        else:
            shutil.copy2(p, out)


def deploy_file(ctx, src, dst, subst_home=False):
    if ctx.dry:
        ctx.log(f"  would deploy {src} -> {dst}")
        return
    back_up(ctx, dst)
    dst.parent.mkdir(parents=True, exist_ok=True)
    if subst_home:
        dst.write_text(src.read_text().replace("__HOME__", str(HOME)))
    else:
        shutil.copy2(src, dst)


def apply_component(ctx, cid):
    if cid == "packages":
        pkgs, missing, avail = core_packages()
        unavail = [p for p in missing if p not in avail]
        ctx.log(f"pacman ({DISTRO_PRETTY}): {len(missing)}/{len(pkgs)} missing, "
                f"{len(avail)} available here, {len(unavail)} not in this distro's repos")
        if unavail:
            ctx.log("  not available on this distro (skipped): " + " ".join(unavail))
        if not avail:
            ctx.log("  nothing to install")
            return
        priv = privilege_cmd()
        if priv is None:
            ctx.log("  no sudo/doas found. Install manually as root:")
            ctx.log("    pacman -S --needed " + " ".join(avail))
            return
        # Use the same synced databases as discovery; avoid a partial upgrade.
        failed = []
        if ctx.run([*priv, "pacman", "-S", "--needed", "--noconfirm",
                    *avail]) != 0:
            ctx.log("  bulk install failed; retrying per-package...")
            for p in avail:
                if ctx.run([*priv, "pacman", "-S", "--needed", "--noconfirm",
                            p]) != 0:
                    failed.append(p)
        installed_now = [p for p in avail if p not in failed]
        ctx.log(f"  installed/attempted ok: {len(installed_now)}"
                + (f"; FAILED: {' '.join(failed)}" if failed else ""))
    elif cid == "aur":
        pkgs = read_pkg_list(REPO / "packages/aur-optional.txt")
        aur = shutil.which("yay") or shutil.which("paru")
        if not pkgs:
            ctx.log("aur: list empty")
        elif not aur:
            ctx.log("aur: yay/paru not found. Bootstrap one (needs base-devel+git):")
            ctx.log("  sudo pacman -S --needed base-devel git")
            ctx.log("  git clone https://aur.archlinux.org/yay-bin.git && "
                    "cd yay-bin && makepkg -si")
            ctx.log("  (then re-run this component)")
        else:
            missing = missing_packages(pkgs)
            if missing:
                ctx.run([aur, "-S", "--needed", "--noconfirm", *missing])
    elif cid == "hypr":
        deploy_dir(ctx, REPO / "config/hypr", HOME / ".config/hypr",
                   subst_home=True)
    elif cid == "quickshell":
        deploy_dir(ctx, REPO / "config/quickshell/inkit",
                   HOME / ".config/quickshell/inkit")
        settings = HOME / '.config/inkit/config.json'
        previous = HOME / '.config/illogical-impulse/config.json'  # name used before Inkit
        if not settings.exists() and previous.is_file():
            deploy_dir(ctx, previous.parent, settings.parent)
        elif not settings.exists():
            deploy_file(ctx, REPO / 'config/inkit/config.json', settings, subst_home=True)
    elif cid == "waffle":
        base = HOME / ".config/quickshell/inkit"
        deploy_dir(ctx, REPO / "config/quickshell/inkit/modules/waffle",
                   base / "modules/waffle")
        deploy_file(ctx,
                    REPO / "config/quickshell/inkit/panelFamilies/WaffleFamily.qml",
                    base / "panelFamilies/WaffleFamily.qml")
        ctx.log("  waffle is dormant unless panelFamily=waffle")
    elif cid == "hud":
        deploy_dir(ctx, REPO / "config/hud", HOME / ".config/hud")
        gen = HOME / ".config/hud/scripts/generate.sh"
        if gen.is_file() and not ctx.dry:
            ctx.run(["bash", str(gen)], check=True)
        elif ctx.dry:
            ctx.log(f"  would run {gen}")
    elif cid == "matugen":
        deploy_dir(ctx, REPO / "config/matugen", HOME / ".config/matugen")
    elif cid == "terminals":
        deploy_dir(ctx, REPO / "config/alacritty", HOME / ".config/alacritty")
        deploy_dir(ctx, REPO / "config/kitty", HOME / ".config/kitty")
        for v in ("gtk-3.0", "gtk-4.0"):
            deploy_dir(ctx, REPO / f"config/{v}", HOME / f".config/{v}")
    elif cid == "bins":
        bindir = HOME / ".local/bin"
        bindir.mkdir(parents=True, exist_ok=True)
        for p in sorted((REPO / "bin").iterdir()):
            if p.is_file():
                deploy_file(ctx, p, bindir / p.name)
                if not ctx.dry:
                    os.chmod(bindir / p.name, 0o755)
        link = bindir / "qs"
        if ctx.dry:
            ctx.log(f"  would symlink {link} -> quickshell")
        else:
            back_up(ctx, link)
            os.symlink("quickshell", link)
            ctx.log(f"  symlink: {link} -> quickshell")
    elif cid == "systemd":
        sdir = HOME / ".config/systemd/user"
        deploy_file(ctx, REPO / "systemd/quickshell.service",
                    sdir / "quickshell.service")
        deploy_dir(ctx, REPO / "systemd/quickshell.service.d",
                    sdir / "quickshell.service.d")
        for unit in sorted((REPO / 'systemd').glob('*.service')):
            if unit.name.startswith(('noctalia-', 'ink-')):
                deploy_file(ctx, unit, sdir / unit.name)
        deploy_file(ctx, REPO / 'systemd/noctalia-wallpaper.timer', sdir / 'noctalia-wallpaper.timer')
        if not ctx.dry and shutil.which("systemctl"):
            ctx.run(["systemctl", "--user", "daemon-reload"])
            ctx.run(["systemctl", "--user", "enable", "quickshell.service"])
            if (REPO / '.git').exists() and shutil.which('git'):
                ctx.run(['git', 'config', 'core.hooksPath', str(REPO / '.githooks')])
            if subprocess.run(["systemctl", "--user", "cat", "hypridle.service"],
                              capture_output=True).returncode == 0:
                ctx.run(["systemctl", "--user", "enable", "hypridle.service"])
    elif cid == "wallpapers":
        for p in sorted((REPO / 'wallpapers/Ink').glob('*.jpg')):
            target = HOME / 'Pictures/Ink' / p.name
            if not target.exists():
                deploy_file(ctx, p, target)
        wdir = HOME / "Pictures/Wallpapers"
        for p in sorted((REPO / "wallpapers").iterdir()):
            if p.is_file() and p.suffix.lower() in ('.jpg', '.png', '.webp'):
                dst = wdir / p.name
                if dst.exists():
                    ctx.log(f"  keep existing {dst}")
                else:
                    deploy_file(ctx, p, dst)
    elif cid == "desktop_entries":
        adir = HOME / ".local/share/applications"
        for p in sorted((REPO / "applications").glob("*.desktop")):
            deploy_file(ctx, p, adir / p.name, subst_home=True)
        if not ctx.dry and shutil.which("update-desktop-database"):
            ctx.run(["update-desktop-database", str(adir)])
    elif cid == "fonts":
        fdir = HOME / ".local/share/fonts"
        for p in sorted((REPO / "fonts").iterdir()):
            if p.is_file():
                deploy_file(ctx, p, fdir / p.name)
        if not ctx.dry and shutil.which("fc-cache"):
            ctx.run(["fc-cache", "-f"])
    elif cid == "spotify":
        extdir = HOME / ".config/spicetify/Extensions"
        extdir.mkdir(parents=True, exist_ok=True)
        # Our authored patch always deploys; upstream adblock.js only if
        # missing (the daily updater refreshes it afterwards).
        deploy_file(ctx, REPO / "config/spicetify/Extensions/adblock-productstate-patch.js",
                    extdir / "adblock-productstate-patch.js")
        upstream = REPO / "config/spicetify/Extensions/adblock.js"
        if (extdir / "adblock.js").exists():
            ctx.log("  keep existing adblock.js (auto-updater refreshes it)")
        else:
            deploy_file(ctx, upstream, extdir / "adblock.js")
        sdir = HOME / ".config/systemd/user"
        for unit in ("spicetify-adblockify-update.service",
                     "spicetify-adblockify-update.timer"):
            deploy_file(ctx, REPO / "systemd" / unit, sdir / unit)
        spice = HOME / ".spicetify/spicetify"
        if not ctx.dry and shutil.which("systemctl"):
            ctx.run(["systemctl", "--user", "daemon-reload"])
            ctx.run(["systemctl", "--user", "enable", "--now",
                     "spicetify-adblockify-update.timer"])
        if spice.is_file():
            # Script is safe while Spotify runs (it postpones apply).
            ctx.run(["bash", str(HOME / ".local/bin/spicetify-update-adblockify")])
        elif ctx.dry:
            ctx.log("  would run spicetify-update-adblockify (needs ~/.spicetify/spicetify)")
        else:
            ctx.log("  spicetify binary not found at ~/.spicetify/spicetify.")
            ctx.log("  Install: AUR 'spicetify-cli', or GitHub release binary,")
            ctx.log("  then run: ~/.local/bin/spicetify-update-adblockify")
        ctx.log("  Spotify itself: install via Flatpak/AUR (not in pacman.txt).")
    elif cid == "grub_sddm":
        ctx.log("GRUB/SDDM themes live in config/hud/{grub,sddm}.")
        ctx.log("  GRUB (sudo, manual):  bash ~/.config/hud/grub/install.sh")
        ctx.log("  SDDM: copy ~/.config/hud/sddm/* to /usr/share/sddm/themes/ii-hud")
        ctx.log("        and set Current=ii-hud in /etc/sddm.conf.d/*.conf")


def apply_all(sel, dry):
    ctx = Ctx(dry_run=dry)
    ctx.log(f"== apply (dry={dry}) backup={BACKUP_DIR if not dry else '(none)'} ==")
    for cid, _label, _on, _desc in COMPONENTS:
        if sel.get(cid):
            ctx.log(f"[{cid}]")
            try:
                apply_component(ctx, cid)
            except Exception as e:  # keep going; report at end
                ctx.log(f"  ERROR: {e}")
    if not dry:
        ctx.log(f"saved choices -> {save_choices(sel)}")
    ctx.log("done. Start Hyprland or run: qs -c inkit")
    return ctx.lines


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def do_check(sel):
    """Return (problems, warnings). Problems fail the check; warnings
    (distro/version quirks) are advisory only."""
    problems, warnings = [], []
    warnings.append(f"distro: {DISTRO_PRETTY} (id={DISTRO_ID})")
    pkgs, missing, avail = core_packages()
    unavail = [p for p in missing if p not in avail]
    if avail:
        problems.append(f"packages missing ({len(avail)}): " + " ".join(avail))
    if unavail:
        warnings.append("not in this distro's repos (skipped by installer): "
                        + " ".join(unavail))
    # Runtime version requirements: Lua config needs Hyprland >= 0.55.
    hv = binary_version("hyprland")
    if hv is None:
        warnings.append("hyprland binary not found (config needs >= 0.55, Lua API)")
    else:
        warnings.append(f"hyprland: {hv}")
        ver = re.search(r"(\d+)\.(\d+)", hv)
        if ver and tuple(map(int, ver.groups())) < (0, 55):
            warnings.append("hyprland < 0.55: Lua config (hl.*) may not load")
    qs = binary_version("quickshell") or binary_version("quickshell.bin")
    if qs is None and not (HOME / ".local/bin/quickshell.bin").is_file():
        warnings.append("quickshell not found (extra pkg is 0.3.x; "
                        "AUR quickshell-git is newer if the shell misbehaves)")
    else:
        warnings.append(f"quickshell: {qs or '~/.local/bin/quickshell.bin'}")
    if not (Path("/usr/share/icons/Qogir-Dark").exists()
            or (HOME / ".local/share/icons/Qogir-Dark").exists()):
        warnings.append("Qogir-Dark cursor theme not found "
                        "(XCURSOR_THEME falls back gracefully)")
    pairs = [
        ("hypr", REPO / "config/hypr", HOME / ".config/hypr"),
        ("quickshell", REPO / "config/quickshell/inkit",
         HOME / ".config/quickshell/inkit"),
        ("hud", REPO / "config/hud", HOME / ".config/hud"),
        ("matugen", REPO / "config/matugen", HOME / ".config/matugen"),
    ]
    for name, src, dst in pairs:
        if not dst.exists():
            problems.append(f"{name}: not deployed ({dst})")
            continue
        for p in src.rglob("*"):
            if not p.is_file() or "__pycache__" in p.parts:
                continue
            rel = p.relative_to(src)
            target = dst / rel
            if not target.exists():
                problems.append(f"{name}: missing {rel}")
            else:
                want = p.read_bytes().replace(b"__HOME__", str(HOME).encode())
                if sha(p) != sha(target) and want != target.read_bytes():
                    problems.append(f"{name}: differs {rel}")
    bindir = HOME / ".local/bin"
    for p in sorted((REPO / "bin").iterdir()):
        if p.is_file() and not (bindir / p.name).exists():
            problems.append(f"bins: missing {p.name}")
    return problems, warnings


# ---------------------------------------------------------------- TUI
def tui(sel):
    log = []
    state = {"idx": 0, "top": 0, "dry": False, "status": "Nothing changes until you press Enter."}
    versions = [f"{name} {'found' if shutil.which(name.lower()) else 'not found'}"
                for name in ("Hyprland", "Quickshell")]

    def draw(stdscr):
        stdscr.erase()
        h, w = stdscr.getmaxyx()

        def put(row, text, attr=curses.A_NORMAL):
            if 0 <= row < h and w > 1:
                stdscr.addnstr(row, 0, text, w - 1, attr)

        put(0, "Ink setup  /  Hyprland + Quickshell", curses.A_BOLD)
        put(1, "  ".join([DISTRO_PRETTY, *versions]), curses.A_DIM)
        log_rows = min(len(log), max(0, min(6, h - 12)))
        rows = max(1, h - 7 - log_rows)
        # Scroll so the selected component is always visible.
        state["top"] = min(max(state["top"], state["idx"] - rows + 1), state["idx"])
        for row, (cid, label, _on, _desc) in enumerate(COMPONENTS[state["top"]:state["top"] + rows]):
            selected = state["top"] + row == state["idx"]
            put(3 + row, f"{'>' if selected else ' '} [{'x' if sel[cid] else ' '}] {label}",
                curses.A_REVERSE if selected else curses.A_NORMAL)
        for i, line in enumerate(log[-log_rows:] if log_rows else []):
            put(h - 4 - log_rows + i, line, curses.A_DIM)
        put(h - 4, COMPONENTS[state["idx"]][3])
        put(h - 3, ("PREVIEW ONLY. " if state["dry"] else "") + state["status"], curses.A_BOLD)
        put(h - 2, f"Existing files move to {BACKUP_DIR}", curses.A_DIM)
        put(h - 1, "Up/Down move  Space select  a all  n none  d preview  Enter install  q quit")
        stdscr.refresh()

    def install(stdscr):
        ctx = Ctx(dry_run=state["dry"], log=log.append)
        ctx.stdscr = stdscr
        chosen = [cid for cid, *_ in COMPONENTS if sel[cid]]
        failed = []
        for n, cid in enumerate(chosen, 1):
            log.append(f"[{cid}]")
            state["status"] = f"{n}/{len(chosen)}  {cid}..."
            draw(stdscr)
            try:
                apply_component(ctx, cid)
            except Exception as e:  # keep going; name the failures at the end
                failed.append(cid)
                log.append(f"  ERROR: {e}")
        if not chosen:
            state["status"] = "Select at least one component first."
        elif failed:
            state["status"] = "Failed: " + ", ".join(failed) + ". The rest finished."
        elif state["dry"]:
            state["status"] = "No files changed. Press d, then Enter to install."
        else:
            save_choices(sel)
            state["status"] = "Done. Log in to Hyprland, or press q to quit."

    def run(stdscr):
        stdscr.keypad(True)
        try:
            curses.curs_set(0)
        except curses.error:
            pass  # some terminals cannot hide the cursor
        while True:
            draw(stdscr)
            ch = stdscr.getch()
            if ch in (ord("q"), 27):
                return
            if ch in (curses.KEY_DOWN, ord("j")):
                state["idx"] = (state["idx"] + 1) % len(COMPONENTS)
            elif ch in (curses.KEY_UP, ord("k")):
                state["idx"] = (state["idx"] - 1) % len(COMPONENTS)
            elif ch == ord(" "):
                cid = COMPONENTS[state["idx"]][0]
                sel[cid] = not sel[cid]
            elif ch in (ord("a"), ord("n")):
                sel.update(dict.fromkeys(sel, ch == ord("a")))
            elif ch == ord("d"):
                state["dry"] = not state["dry"]
            elif ch in (curses.KEY_ENTER, 10, 13):
                install(stdscr)

    curses.wrapper(run)
    return sel


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--apply", action="store_true", help="headless apply")
    ap.add_argument("--preset", choices=list(PRESETS), default=None)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--list", action="store_true")
    args = ap.parse_args(argv)
    sel = load_saved()
    if args.preset:
        sel = dict(PRESETS[args.preset])
    if args.list:
        for cid, label, _on, _d in COMPONENTS:
            print(f"{cid:16} {'on ' if sel[cid] else 'off'} {label}")
        return 0
    if args.check:
        problems, warnings = do_check(sel)
        for w in warnings:
            print(f"warn: {w}")
        if problems:
            print("DRIFT/MISSING:")
            for p in problems:
                print(" -", p)
            return 1
        print("in sync: all deployed components match repo, packages present")
        return 0
    if args.apply:
        out = apply_all(sel, dry=args.dry_run)
        print("\n".join(out))
        return 0
    if not sys.stdin.isatty():
        print("no TTY: use --apply, --check, or --list", file=sys.stderr)
        return 2
    if not os.environ.get("TERM") or os.environ["TERM"] == "dumb":
        print("TERM unset/dumb: use --apply, --check, or --list", file=sys.stderr)
        return 2
    try:
        tui(sel)
    except curses.error as e:
        print(f"TUI unavailable ({e}): use --apply, --check, or --list",
              file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
