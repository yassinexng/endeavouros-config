#!/usr/bin/env python3
"""previews.py DIR: keep small previews of the images in DIR; print {path: preview} as JSON."""
import hashlib, json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

KINDS = {'.jpg', '.jpeg', '.png', '.webp', '.avif', '.bmp'}
folder = Path(sys.argv[1])
cache = Path(os.environ.get('XDG_CACHE_HOME') or Path.home() / '.cache') / 'ink/previews'
cache.mkdir(parents=True, exist_ok=True)


def preview(path):
    try:
        info = path.stat()
        key = hashlib.sha1(f'{path}|{info.st_mtime_ns}|{info.st_size}'.encode()).hexdigest()
        target = cache / f'{key}.jpg'
        if target.exists():
            os.utime(target)
        else:
            part = cache / f'.{key}.{os.getpid()}.jpg'
            try:
                subprocess.run(['magick', '-limit', 'thread', '1', '-define', 'jpeg:size=1024x1024', f'{path}[0]',
                                '-auto-orient', '-background', '#181818', '-alpha', 'remove', '-thumbnail', '512x512^>',
                                '-quality', '86', str(part)], check=True, capture_output=True, timeout=30)
                part.replace(target)
            finally:
                part.unlink(missing_ok=True)
        return str(path), str(target)
    except (OSError, subprocess.SubprocessError):
        return None


try:
    files = [p for p in folder.iterdir() if p.suffix.lower() in KINDS and p.is_file()]
except OSError:
    files = []
with ThreadPoolExecutor(2) as pool:
    print(json.dumps(dict(filter(None, pool.map(preview, files)))))
stale = sorted(cache.glob('*.jpg'), key=lambda p: p.stat().st_mtime, reverse=True)[1500:]
for old in stale:
    old.unlink(missing_ok=True)
