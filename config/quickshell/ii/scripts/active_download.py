"""Report changes in partial download sizes while the session menu is open."""
import os
from pathlib import Path
import subprocess
import time


def directory():
    try:
        path = subprocess.check_output(['xdg-user-dir', 'DOWNLOAD'], text=True, timeout=1).strip()
        if os.path.isabs(path):
            return Path(path)
    except (OSError, subprocess.SubprocessError):
        pass
    return Path.home() / 'Downloads'


def snapshot(folder):
    sizes = {}
    try:
        with os.scandir(folder) as entries:
            for entry in entries:
                if not entry.name.endswith(('.part', '.crdownload')):
                    continue
                try:
                    if entry.is_file(follow_symlinks=False):
                        info = entry.stat(follow_symlinks=False)
                        sizes[info.st_dev, info.st_ino] = info.st_size
                except OSError:
                    continue
    except OSError:
        pass
    return sizes


def active(before, after):
    return any(key in before and size > before[key] for key, size in after.items())


if __name__ == '__main__':
    folder = directory()
    previous = snapshot(folder)
    state = None
    while True:
        time.sleep(.75)
        current = snapshot(folder)
        new_state = 'active' if active(previous, current) else 'idle'
        if new_state != state:
            print(new_state, flush=True)
            state = new_state
        previous = current
