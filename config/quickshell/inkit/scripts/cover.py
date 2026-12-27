"""Resolve one remote MPRIS cover without putting its URL in process arguments."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile


def cover(url):
    if not url.lower().startswith(('https://', 'http://')) or any(ord(c) < 32 for c in url):
        return
    cache = Path(os.environ.get('XDG_CACHE_HOME') or Path.home() / '.cache') / 'quickshell/ink-covers'
    cache.mkdir(mode=0o700, parents=True, exist_ok=True)
    target = cache / (hashlib.sha256(url.encode()).hexdigest() + '.jpg')
    if not target.is_file():
        with tempfile.NamedTemporaryFile(dir=cache, delete=False) as tmp:
            path = Path(tmp.name)
        try:
            subprocess.run(['curl', '-q', '-gfL', '--proto', '=http,https', '--max-time', '6',
                            '--max-filesize', '8388608', '-o', str(path), '-K', '-'],
                           input='url = ' + json.dumps(url, ensure_ascii=False) + '\n', text=True,
                           stderr=subprocess.DEVNULL, check=True)
            if not 0 < path.stat().st_size <= 8388608:
                return
            path.replace(target)
        finally:
            path.unlink(missing_ok=True)
        try:
            others = (p for p in cache.glob('*.jpg') if p != target)
            for old in sorted(others, key=lambda p: p.stat().st_mtime, reverse=True)[15:]:
                old.unlink(missing_ok=True)
        except OSError:
            pass
    print(target.absolute().as_uri())


if __name__ == '__main__':
    try:
        cover(sys.stdin.read())
    except (OSError, subprocess.CalledProcessError):
        sys.exit(1)
