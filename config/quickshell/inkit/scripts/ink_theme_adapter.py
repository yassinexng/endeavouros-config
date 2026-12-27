"""Export opt-in fragments from InkFx, without changing host configuration."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess


ADAPTERS = ('hyprland', 'kitty', 'alacritty', 'kde', 'gtk', 'brave', 'hyprlock')
MARKER = '.ink-adapter.json'


def rgb(color):
    return [int(color[i:i + 2], 16) for i in (1, 3, 5)]


def render(name, p):
    b, s, t, a, f, m = (p[key] for key in ('background', 'surface', 'text', 'accent', 'focus', 'muted'))
    for color in (b, s, t, a, f, m):
        if not isinstance(color, str) or not re.fullmatch(r'#[0-9a-fA-F]{6}', color):
            raise ValueError('Expected opaque #RRGGBB palette colors')
    r, gi, go = (p[key] for key in ('radius', 'gapIn', 'gapOut'))
    if any(type(n) is not int or not 0 <= n <= 64 for n in (r, gi, go)):
        raise ValueError('Invalid palette geometry')

    def rgba(color):
        return f'rgba({color[1:]}ff)'

    if name == 'hyprland':
        return 'ink.lua', f'''hl.config({{
    general = {{ gaps_in = {gi}, gaps_out = {go},
        ["col.active_border"] = "{rgba(f)}", ["col.inactive_border"] = "{rgba(m)}" }},
    decoration = {{ rounding = {r}, active_opacity = 1.0, inactive_opacity = 1.0 }}
}})
'''
    if name == 'hyprlock':
        return 'ink.conf', (f'$ink_text = {rgba(t)}\n$ink_surface = {rgba(b)}\n'
                            f'$ink_focus = {rgba(f)}\n')
    if name in ('kitty', 'alacritty'):
        source = Path(__file__).with_name('colors') / 'terminal/scheme-base.json'
        ansi = json.loads(source.read_text())['dark']
        colors = [ansi[f'term{i}'] for i in range(16)]
        if name == 'kitty':
            return 'ink.conf', (f'foreground {t}\nbackground {b}\ncursor {a}\n'
                                f'selection_foreground {b}\nselection_background {f}\n'
                                f'active_tab_foreground {b}\nactive_tab_background {f}\n'
                                f'inactive_tab_foreground {t}\ninactive_tab_background {s}\n'
                                f'window_padding_width {gi}\nbackground_opacity 1.0\n'
                                + ''.join(f'color{i} {c}\n' for i, c in enumerate(colors)))
        toml = (f'[window]\nopacity = 1.0\npadding = {{ x = {gi}, y = {gi} }}\n'
                f'[colors.primary]\nforeground = "{t}"\nbackground = "{b}"\n'
                f'[colors.cursor]\ntext = "{b}"\ncursor = "{a}"\n'
                f'[colors.selection]\ntext = "{b}"\nbackground = "{f}"\n')
        for section, values in (('normal', colors[:8]), ('bright', colors[8:])):
            toml += f'[colors.{section}]\n' + ''.join(
                f'{key} = "{color}"\n' for key, color in zip(
                    'black red green yellow blue magenta cyan white'.split(), values))
        return 'ink.toml', toml
    if name == 'kde':
        groups = dict(View=(b, t), Window=(s, t), Button=(s, t), Selection=(f, b), Tooltip=(s, t))
        scheme = '[General]\nName=Inkit Adapter\n'
        for key, (bg, fg) in groups.items():
            scheme += (f'\n[Colors:{key}]\nBackgroundNormal={",".join(map(str, rgb(bg)))}\n'
                       f'ForegroundNormal={",".join(map(str, rgb(fg)))}\n')
        return 'InkitAdapter.colors', scheme
    if name == 'gtk':
        return 'ink.css', (f'@define-color theme_bg_color {s};\n@define-color theme_fg_color {t};\n'
                           f'@define-color theme_base_color {b};\n@define-color theme_text_color {t};\n'
                           f'@define-color theme_selected_bg_color {f};\n@define-color theme_selected_fg_color {b};\n'
                           'window, dialog, menu { background-color: @theme_bg_color; color: @theme_fg_color; }\n'
                           'selection, treeview.view:selected { background-color: @theme_selected_bg_color; '
                           'color: @theme_selected_fg_color; }\n')
    return 'manifest.json', json.dumps({
        'manifest_version': 3, 'name': 'Inkit Adapter', 'version': '1.0',
        'theme': {'colors': {'frame': rgb(b), 'toolbar': rgb(s), 'tab_text': rgb(t),
                             'tab_background_text': rgb(t), 'bookmark_text': rgb(t)}}
    }, indent=2) + '\n'


def digest(data):
    return hashlib.sha256(data).hexdigest()


def apply(name, directory, palette):
    filename, text = render(name, palette)
    data = text.encode()
    directory.mkdir()  # Never overwrite even an empty existing directory.
    target = directory / filename
    try:
        target.write_bytes(data)
        (directory / MARKER).write_text(json.dumps([name, digest(data)]))
    except OSError:
        target.unlink(missing_ok=True)
        (directory / MARKER).unlink(missing_ok=True)
        directory.rmdir()
        raise


def revert(name, directory):
    if directory.is_symlink():
        raise ValueError('Refusing to revert through a symlink')
    marker = directory / MARKER
    if marker.is_symlink():
        raise ValueError('Refusing to use a symlinked marker')
    recorded, checksum = json.loads(marker.read_text())
    filenames = dict(hyprland='ink.lua', kitty='ink.conf', alacritty='ink.toml',
                     kde='InkitAdapter.colors', gtk='ink.css', brave='manifest.json', hyprlock='ink.conf')
    target = directory / filenames[name]
    if recorded != name or target.is_symlink() or digest(target.read_bytes()) != checksum:
        raise ValueError('Adapter does not match the export; leaving it untouched')
    target.unlink()
    marker.unlink()
    if not any(directory.iterdir()):
        directory.rmdir()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('operation', choices=('apply', 'revert'))
    parser.add_argument('adapter', choices=ADAPTERS)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--palette', type=Path, help='use a saved inkFx adapterPalette snapshot')
    args = parser.parse_args()
    try:
        if args.operation == 'revert':
            revert(args.adapter, args.directory)
        else:
            snapshot = args.palette.read_text() if args.palette else subprocess.check_output(
                ['qs', '-c', 'inkit', 'ipc', 'call', 'inkFx', 'adapterPalette'], text=True, timeout=5)
            apply(args.adapter, args.directory, json.loads(snapshot))
    except (OSError, KeyError, TypeError, ValueError, subprocess.SubprocessError) as error:
        parser.exit(1, f'Adapter {args.operation} failed: {error}\n')


if __name__ == '__main__':
    main()
