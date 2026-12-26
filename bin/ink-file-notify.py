#!/usr/bin/env python3
import ctypes
import ctypes.util
import os
import select
import struct
import subprocess
import time
from datetime import datetime

HOME = os.path.expanduser('~')
ROOTS = [f"{HOME}/Downloads", f"{HOME}/Documents"]
LOG = os.path.join(HOME, '.local/state/ink-file-notify.log')

EXCLUDE_NAMES = {
    ".cache", ".git", ".mozilla", ".npm", ".cargo", ".rustup", ".gradle",
    "node_modules", "__pycache__", "venv", ".venv", "snap", "Trash",
}
SKIP_SUFFIX = (
    ".tmp", ".part", ".aria2", ".crdownload", ".partial", ".swp", ".swx", ".lock",
)
SKIP_PREFIX = (".", "~$")

IN_CREATE = 0x00000100
IN_MOVED_TO = 0x00000080
IN_ISDIR = 0x40000000
IN_Q_OVERFLOW = 0x00004000
IN_IGNORED = 0x00008000
IN_ONLYDIR = 0x01000000

libc = ctypes.CDLL(ctypes.util.find_library("c"), use_errno=True)
libc.inotify_init1.argtypes = [ctypes.c_int]
libc.inotify_init1.restype = ctypes.c_int
libc.inotify_add_watch.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_uint32]
libc.inotify_add_watch.restype = ctypes.c_int

wd_path = {}


def log(msg):
    try:
        os.makedirs(os.path.dirname(LOG), exist_ok=True)
        with open(LOG, "a", encoding="utf-8") as f:
            f.write(msg + "\n")
    except Exception:
        pass


def excluded(rel):
    if rel in (".", ""):
        return False
    for part in rel.split(os.sep):
        if part.startswith(".") or part in EXCLUDE_NAMES:
            return True
    return False


def add_watch(fd, path):
    wd = libc.inotify_add_watch(
        fd, os.fsencode(path), IN_CREATE | IN_MOVED_TO | IN_ONLYDIR
    )
    if wd < 0:
        return None
    wd_path[wd] = path
    return wd


def add_tree(fd, root):
    for dirpath, dirnames, _ in os.walk(root):
        dirnames[:] = [
            d for d in dirnames if not (d.startswith(".") or d in EXCLUDE_NAMES)
        ]
        add_watch(fd, dirpath)


def notify(rel, count):
    title = 'New file in ~' if count == 1 else f'{count} new files in ~'
    body = rel if count == 1 else f'{rel} and {count - 1} more'
    try:
        # Reap each sender, even when the notification server is unavailable.
        subprocess.run(
            [
                "notify-send", "-a", "File Watch", "-i", "folder",
                "-u", "normal", title, body,
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=2,
        )
    except Exception as e:
        log(f"notify-send failed: {e!r}")


def should_notify(name, path):
    if name.startswith(SKIP_PREFIX):
        return False
    if name.lower().endswith(SKIP_SUFFIX):
        return False
    return not excluded(os.path.relpath(path, HOME))


def main():
    fd = libc.inotify_init1(0)
    if fd < 0:
        raise OSError(ctypes.get_errno(), "inotify_init1 failed")
    for root in ROOTS:
        if os.path.isdir(root):
            add_tree(fd, root)
    log(f"--- watcher started pid={os.getpid()} roots={ROOTS} watches={len(wd_path)} ---")

    count = 0
    deadline = 0
    while True:
        if count:
            remaining = deadline - time.monotonic()
            if remaining <= 0 or not select.select([fd], [], [], remaining)[0]:
                notify(first, count)
                count = 0
                continue
        try:
            data = os.read(fd, 65536)
        except InterruptedError:
            continue
        except OSError as e:
            log(f"read error {e!r}")
            time.sleep(1)
            continue

        i = 0
        while i + 16 <= len(data):
            wd, mask, _cookie, length = struct.unpack_from("iIII", data, i)
            i += 16
            name = data[i:i + length].split(b"\0", 1)[0].decode("utf-8", "replace")
            i += length

            if mask & IN_Q_OVERFLOW:
                log("queue overflow")
                continue
            if mask & IN_IGNORED:
                continue
            base = wd_path.get(wd)
            if base is None:
                continue

            path = os.path.join(base, name) if name else base
            if mask & IN_ISDIR:
                if (mask & (IN_CREATE | IN_MOVED_TO)) and not excluded(
                    os.path.relpath(path, HOME)
                ):
                    add_tree(fd, path)
                continue
            if name and (mask & (IN_CREATE | IN_MOVED_TO)) and should_notify(name, path):
                rel = os.path.relpath(path, HOME)
                log(f"{datetime.now():%Y-%m-%d %H:%M:%S}\t{rel}")
                if not count:
                    first = rel
                    deadline = time.monotonic() + 0.45
                count += 1


if __name__ == "__main__":
    main()
