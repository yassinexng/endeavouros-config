"""Guided native package installation and desktop deployment."""
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

import setup


COMMON = '''hyprland quickshell hypridle hyprlock hyprpolkitagent
xdg-desktop-portal-hyprland pipewire wireplumber playerctl brightnessctl
power-profiles-daemon grim slurp wl-clipboard matugen cliphist cava bluez
gnome-keyring jq git alacritty kitty dolphin curl fontconfig'''.split()
EXTRAS = {
    'apt-get': '''imagemagick network-manager libnotify-bin python3-pil python3-psutil
        fonts-jetbrains-mono fonts-noto-core fonts-inter qt6-wayland qml6-module-qtquick
        qml6-module-qtquick-controls qml6-module-qtquick-layouts qml6-module-qtquick-window
        qml6-module-qtquick-shapes qml6-module-qtquick-effects qml6-module-qtquick-templates
        qml6-module-qt-labs-folderlistmodel qml6-module-qt-labs-synchronizer
        qml6-module-qt5compat-graphicaleffects qml6-module-qtpositioning qml6-module-qtcore
        qml6-module-qtqml-workerscript qml6-module-org-kde-kirigami
        qml6-module-org-kde-syntaxhighlighting libqt6svg6''',
    'dnf': '''ImageMagick NetworkManager libnotify python3-pillow python3-psutil
        jetbrains-mono-fonts google-noto-sans-fonts rsms-inter-fonts qt6-qtbase
        qt6-qtdeclarative qt6-qtsvg qt6-qtwayland qt6-qt5compat qt6-qtpositioning
        kf6-kirigami kf6-syntax-highlighting''',
    'zypper': '''ImageMagick NetworkManager libnotify-tools python3-Pillow python3-psutil
        jetbrains-mono-fonts google-noto-fonts qt6-declarative-imports qt6-wayland
        qt6-5compat-imports qt6-positioning-imports kf6-kirigami-imports
        kf6-syntax-highlighting-imports''',
}


def manager():
    info = Path('/etc/os-release').read_text()
    ids = set(' '.join(re.findall(r'^(?:ID|ID_LIKE)=(.*)$', info, re.M)).replace('"', '').split())
    for name, family in [('pacman', {'arch', 'manjaro', 'endeavouros', 'cachyos'}),
                         ('apt-get', {'debian', 'ubuntu'}), ('dnf', {'fedora', 'rhel'}),
                         ('zypper', {'suse', 'opensuse', 'opensuse-tumbleweed'})]:
        if ids & family and shutil.which(name):
            return name
    return next((m for m in ['pacman', *EXTRAS] if shutil.which(m)), None)


def packages(pm):
    if pm == 'pacman':
        return setup.read_pkg_list(setup.REPO / 'packages/pacman.txt')
    return COMMON + EXTRAS[pm].split()


def output(*args):
    return subprocess.run(args, text=True, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL).stdout


def install(pm):
    admin = shutil.which('sudo') or shutil.which('doas')
    if not admin:
        raise SystemExit('Install sudo or doas, or use --no-packages after installing dependencies.')
    wanted = packages(pm)
    if pm == 'pacman':
        available = set(output(pm, '-Slq').split()) | set(output(pm, '-Qq').split())
        command = [admin, pm, '-S', '--needed']
    elif pm == 'apt-get':
        subprocess.run([admin, pm, 'update'], check=True)
        available = set(re.findall(r'^Package: (\S+)', output('apt-cache', 'show', *wanted), re.M))
        command = [admin, pm, 'install']
    elif pm == 'dnf':
        available = set(output('dnf', '-q', 'repoquery', '--queryformat', '%{name}\\n', *wanted).split())
        command = [admin, pm, 'install']
    else:
        from xml.etree import ElementTree
        listing = output('zypper', '--non-interactive', '--xmlout', 'search',
                         '--type', 'package', '--match-exact', *wanted)
        try:
            available = {item.get('name') for item in ElementTree.fromstring(listing).iter('solvable')}
        except ElementTree.ParseError:
            raise SystemExit('Cannot read zypper package listings. Refresh repositories and retry.')
        command = [admin, pm, 'install']
    if not set(wanted).intersection(available):
        raise SystemExit('Cannot read package listings. Refresh your package manager and retry.')
    missing = sorted(set(wanted) - available)
    if missing:
        print('Unavailable in enabled repositories:', ', '.join(missing))
    chosen = [p for p in wanted if p in available]
    if chosen:
        subprocess.run(command + chosen, check=True)


def check_runtime():
    missing = [cmd for cmd in ('Hyprland', 'hyprctl', 'systemctl', 'jq', 'magick', 'alacritty')
               if not shutil.which(cmd)]
    if not any(p.is_file() and os.access(p, os.X_OK) for p in [
        setup.HOME / '.local/bin/quickshell.bin',
        *(Path(d) / exe for d in ('/usr/bin', '/usr/local/bin') for exe in ('quickshell','qs','quickshell.bin'))]):
        missing.append('Quickshell (quickshell or qs)')
    for module in ('PIL', 'psutil'):
        if subprocess.run(['/usr/bin/python3', '-I', '-c', 'import '+module],
                          stderr=subprocess.DEVNULL).returncode:
            missing.append(module)
    if missing:
        raise SystemExit('Missing: '+', '.join(missing)+'\nInstall these for your release and rerun ./initiate.sh. No desktop files changed.')
    version = re.search(r'(\d+)\.(\d+)\.', output('Hyprland','--version'))
    if not version or tuple(map(int, version.groups())) < (0, 55):
        raise SystemExit('This desktop needs Lua-capable Hyprland (0.55+, tested on 0.57). Upgrade and retry.')
    result = subprocess.run(['Hyprland', '--verify-config', '--config', str(setup.REPO/'config/hypr/hyprland.lua')],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode or 'config ok' not in result.stdout.lower():
        raise SystemExit('Hyprland could not validate this configuration:\n' + result.stdout[-1200:])


def main(mode):
    pm = manager()
    print('\nInk desktop  /  Hyprland + Quickshell\n')
    print('Package manager:', pm or 'use existing packages')
    print('Installs the Ink sidebar, adaptive theme, shortcuts, terminals, helpers, fonts, services and wallpapers.')
    print('Set INK_REMOTE_ART=0 in the shell session to use local album covers only.')
    print('Existing configs will be moved to', setup.BACKUP_DIR)
    print('Hyprland startup mutes the mic and disables the camera and Bluetooth by default.')
    if mode == '--dry-run':
        print('Package candidates:', ' '.join(packages(pm)) if pm else 'none')
        print('Preview only. No changes made.')
        return
    if not sys.stdin.isatty() or input('Continue? [y/N] ').strip().lower() not in ('y','yes'):
        raise SystemExit('Cancelled.')
    if pm and mode != '--no-packages':
        print('1/3  Checking native packages…', flush=True)
        install(pm)
    print('2/3  Checking desktop compatibility…', flush=True)
    check_runtime()
    print('3/3  Setting up Ink…', flush=True)
    setup.BACKUP_DIR.mkdir(mode=0o700, parents=True, exist_ok=False)
    ctx = setup.Ctx(log=print)
    for component in ('wallpapers','fonts','bins','quickshell','matugen','terminals','hypr','hud','systemd'):
        setup.apply_component(ctx, component)
    if not (setup.HOME / '.config/hypr/hyprland.lua').is_file():
        raise SystemExit('Hyprland configuration was not installed. Check the backup path above.')
    print('\nBackup:', setup.BACKUP_DIR)
    if os.getenv('HYPRLAND_INSTANCE_SIGNATURE') and os.getenv('WAYLAND_DISPLAY'):
        subprocess.run(['hyprctl','reload'], check=True)
        subprocess.run(['systemctl','--user','import-environment','WAYLAND_DISPLAY','HYPRLAND_INSTANCE_SIGNATURE','XDG_CURRENT_DESKTOP'], check=True)
        subprocess.run(['systemctl','--user','restart','quickshell.service'], check=True)
        subprocess.run(['systemctl','--user','is-active','quickshell.service'], check=True)
        print('Ink is running. Press Super+W for wallpapers.')
    else:
        print('Setup complete. Log out, select Hyprland on your login screen, then press Super+W.')


if __name__ == '__main__':
    try:
        main(sys.argv[1])
    except (OSError, subprocess.CalledProcessError) as e:
        raise SystemExit(f'Setup stopped: {e}\nCheck the backup path printed above.') from None
