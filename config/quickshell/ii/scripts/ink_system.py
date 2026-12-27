"""Detect Ink dependencies and query native package managers without installing updates."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from xml.etree import ElementTree

COMMANDS = {
    'arch': ['checkupdates'],
    'apt': ['apt', 'list', '--upgradable'],
    'dnf': ['dnf', '-q', '--cacheonly', 'check-update'],
    'zypp': ['zypper', '--non-interactive', '--no-refresh', '--xmlout', 'list-updates'],
}
UPDATE_APPS = {
    'arch': ['pamac-manager', 'octopi'],
    'apt': ['mintupdate', 'update-manager', 'pop-shop'],
    'dnf': ['nobara-sync'],
    'zypp': [],
}
TERMINALS = ('xdg-terminal-exec', 'x-terminal-emulator', 'kitty', 'alacritty', 'konsole', 'gnome-terminal')


def backend(ids):
    for name in ids:
        if name in ('arch', 'manjaro', 'endeavouros', 'garuda', 'cachyos'):
            return 'arch'
        if name in ('debian', 'ubuntu', 'linuxmint', 'pop', 'zorin'):
            return 'apt'
        if name in ('fedora', 'nobara', 'rhel'):
            return 'dnf'
        if name.startswith('opensuse') or name == 'suse':
            return 'zypp'
    return None


def host(paths=('/etc/os-release', '/usr/lib/os-release')):
    for path in paths:
        if Path(path).is_file():
            info = dict(line.split('=', 1) for line in Path(path).read_text().splitlines()
                        if line.startswith(('ID=', 'ID_LIKE=')))
            return [word for k in ('ID', 'ID_LIKE') for word in info.get(k, '').strip('"\'').split()]
    return []


def count(kind, status, output):
    if kind == 'arch' and status == 2:
        return 0
    if status and not (kind == 'dnf' and status == 100):
        raise ValueError('package manager returned %s' % status)
    if kind == 'zypp':
        return len(ElementTree.fromstring(output).findall('.//update-list/update'))
    pattern = {'arch': r'^\S+\s+\S+\s+->\s+', 'apt': r'^[\w.+-]+/\S+\s+',
               'dnf': r'^\S+\.\w+\s+\S+\s+\S+'}[kind]
    return sum(bool(re.match(pattern, line)) for line in output.splitlines())


def update_count(kind):
    result = subprocess.run(COMMANDS[kind], capture_output=True, text=True, timeout=90,
                            env=dict(os.environ, LC_ALL='C'))
    return count(kind, result.returncode, result.stdout)


def xdg(name, fallback):
    return Path(os.getenv('XDG_' + name + '_HOME') or Path.home() / fallback)


def app_settings():
    from ink_schema import migrate, parse, resolve

    directory = xdg('CONFIG', '.config') / 'illogical-impulse'
    def read(name):
        path = directory / name
        return parse(path.read_bytes()) if path.exists() else {}
    return resolve(migrate(read('config.json')), read('hooks.json'))['values']


def executable(*choices):
    return next((path for name in choices if (path := shutil.which(name))), None)


def runtime(label, command, remedy, *, marker=None, env=None, timeout=4):
    try:
        result = subprocess.run(command, capture_output=True, text=True, timeout=timeout, env=env)
        if not result.returncode and (marker is None or marker in result.stdout + result.stderr):
            detail = result.stdout.splitlines() if label.endswith('version') else []
            print(f'{label}: OK' + (f' ({detail[0]})' if detail else ''))
            return
    except (OSError, subprocess.TimeoutExpired):
        pass
    print(f'{label}: unavailable — {remedy}')


def doctor(ids, kind, supported):
    root = Path(__file__).resolve().parent.parent
    print('System:', ' '.join(ids), '| update checks:', kind if supported else 'unavailable')
    if kind == 'arch' and not supported:
        print('Arch updates: check pacman-contrib/checkupdates; updates are optional')
    for key, fallback in [('CONFIG', '.config'), ('STATE', '.local/state'), ('CACHE', '.cache')]:
        print(f'XDG {key}: {xdg(key, fallback)}')
    for name in ('hyprctl', 'pavucontrol', 'jq', 'grim'):
        print(f'{name}: {executable(name) or "missing"}')
    try:
        apps = app_settings()
    except (OSError, ValueError):
        print('App overrides: invalid — repair config.json or hooks.json')
        apps = {}
    for label, key, choices in [('Terminal', 'apps.terminal', TERMINALS),
                                ('File manager opener', None, ('xdg-open', 'thunar', 'dolphin', 'nautilus')),
                                ('Update app', 'apps.update', UPDATE_APPS.get(kind, []) + ['plasma-discover', 'gnome-software'])]:
        selected = ('configured override' if apps.get(key) else executable(*choices))
        print(f'{label}: {selected or "unavailable — configure a local app or omit the action"}')
    for label, pattern in [('Keyboard lighting', '/sys/class/leds/*kbd_backlight*'),
                           ('Battery', '/sys/class/power_supply/BAT*'), ('Camera', '/dev/video*')]:
        print(f'{label}: {"detected" if any(Path("/").glob(pattern[1:])) else "not detected — hardware action unavailable"}')
    for label, args, remedy in [
        ('PipeWire', ['wpctl', 'status'], 'check the user PipeWire/WirePlumber services'),
        ('PulseAudio compatibility', ['pactl', 'info'], 'check the PulseAudio-compatible service'),
        ('VPN profile', ['nmcli', '-t', '-f', 'TYPE', 'connection', 'show'], 'check NetworkManager and configure a VPN profile'),
        ('Bluetooth', ['bluetoothctl', 'show'], 'check BlueZ and the controller'),
        ('UPower', ['upower', '-e'], 'check the UPower service'),
        ('Phone provider', ['kdeconnect-cli', '--list-available', '--id-only'], 'check KDE Connect')]:
        runtime(label, args, remedy, marker='vpn' if label == 'VPN profile' else None)
    for label, hook in [('Camera toggle', 'noctalia-camera-toggle'), ('Phone actions', 'phonectl')]:
        path = Path.home() / '.local/bin' / hook
        print(f'{label}: {executable(str(path)) or "unavailable — optional local hook missing"}')

    qs = os.getenv('INK_TEST_QS') or executable('quickshell.bin', 'quickshell', 'qs') or 'qs'
    runtime('Hyprland version', ['Hyprland', '--version'], 'check Hyprland installation')
    runtime('Quickshell version', [qs, '--version'], 'point INK_TEST_QS at the actual binary')
    with tempfile.TemporaryDirectory(dir=xdg('CACHE', '.cache') if xdg('CACHE', '.cache').is_dir() else None) as temp:
        lua = Path(temp) / 'probe.lua'
        lua.write_text('assert(_VERSION)\n')
        runtime('Hyprland Lua', ['Hyprland', '--verify-config', '-c', str(lua)],
                'use a Lua-capable Hyprland build')
        imports = {'QtQuick', 'Quickshell'}
        for source in root.rglob('*.qml'):
            imports.update(re.findall(r'^import ((?:Qt|Quickshell)\w*(?:\.\w+)*)', source.read_text(), re.M))
        probe = Path(temp) / 'shell.qml'
        probe.write_text(''.join(f'import {name}\n' for name in sorted(imports)) +
                         'ShellRoot { Timer { running: true; interval: 0; onTriggered: { console.log("INK_IMPORTS_OK"); Qt.quit() } } }\n')
        env = dict(os.environ, QT_QPA_PLATFORM='offscreen', QSG_RHI_BACKEND='software')
        for name in ('QS_CONFIG_NAME', 'QS_CONFIG_PATH', 'QS_MANIFEST'):
            env.pop(name, None)
        runtime('QML runtime imports', [qs, '-p', str(probe)],
                'check Qt Quick modules and the Quickshell build; try the actual binary',
                marker='INK_IMPORTS_OK', env=env, timeout=8)
    for family in ('Google Sans Flex', 'JetBrains Mono NF', 'Material Symbols Rounded', 'Readex Pro', 'Space Grotesk'):
        runtime(f'Font {family}', ['fc-match', '-f', '%{family}', family],
                'check Fontconfig and the requested family (fallback is not an exact match)', marker=family)
    return 0


def main(action):
    ids = host()
    kind = backend(ids)
    cmd = COMMANDS.get(kind)
    supported = bool(cmd and shutil.which(cmd[0])) and not Path('/run/ostree-booted').exists()
    if action == 'doctor':
        return doctor(ids, kind, supported)
    if not supported:
        return 1
    if action == 'probe':
        return 0
    if action == 'open':
        for app in UPDATE_APPS[kind] + ['plasma-discover', 'gnome-software']:
            if shutil.which(app):
                os.execlp(app, app)
        for app in TERMINALS:
            if shutil.which(app):
                sep = [] if app == 'xdg-terminal-exec' else ['--' if app == 'gnome-terminal' else '-e']
                os.execvp(app, [app, *sep, 'sh', '-c', '"$@"; read -r _', 'updates', *cmd])
        return 1
    if action != 'count':
        return 2
    try:
        print(update_count(kind))
    except (OSError, ValueError, ElementTree.ParseError, subprocess.TimeoutExpired) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1] if len(sys.argv) == 2 else 'doctor'))
