#!/usr/bin/env python3
import sys
import os
import json
import hashlib
import tempfile
import re

def clean_title(title):
    # Remove things like "(feat. ...)", "[Official Video]", "(Remastered 2011)"
    cleaned = re.sub(r'\s*(\([^\)]*\)|\[[^\]]*\])', '', title)
    cleaned = re.sub(r'\s+', ' ', cleaned).strip()
    return cleaned if cleaned else title

def fetch_from_lrclib(artist, title, duration=0):
    import urllib.request
    import urllib.parse
    import time
    from difflib import SequenceMatcher
    deadline = time.monotonic() + 7
    plain = None
    headers = {'User-Agent': 'NoctaliaShell/1.0 (https://github.com/noctalia)'}

    # 1. Try direct /api/get
    try:
        params = urllib.parse.urlencode(dict(artist_name=artist, track_name=title, **({'duration': duration} if duration else {})))
        req = urllib.request.Request(f'https://lrclib.net/api/get?{params}', headers=headers)
        with urllib.request.urlopen(req, timeout=3) as resp:
            data = json.loads(resp.read().decode('utf-8'))
            if data.get('syncedLyrics'):
                return data['syncedLyrics']
            plain = data.get('plainLyrics')
    except Exception:
        pass

    # 2. Try search with artist + clean title
    c_title = clean_title(title)
    primary = re.split(r', |; | feat\. | ft\. ', artist, flags=re.I)[0].strip()
    queries = dict.fromkeys([f"{primary} {c_title}".strip(), c_title])
    def norm(value):
        return re.sub(r'[\W_]+', ' ', value.casefold()).strip()

    for q in queries:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        try:
            params = urllib.parse.urlencode({'q': q.strip()})
            req = urllib.request.Request(f'https://lrclib.net/api/search?{params}', headers=headers)
            with urllib.request.urlopen(req, timeout=min(3, remaining)) as resp:
                data = json.loads(resp.read().decode('utf-8'))
                matches = []
                for item in data:
                    name = item.get('trackName') or item.get('name') or ''
                    actual = norm(item.get('artistName') or '')
                    if primary and f' {norm(primary)} ' not in f' {actual} ':
                        continue
                    similarity = SequenceMatcher(None, norm(c_title), norm(clean_title(name))).ratio()
                    if similarity < .8:
                        continue
                    delta = abs(duration - float(item['duration'])) if duration and item.get('duration') else 0
                    if delta > 12:
                        continue
                    score = similarity + (norm(name) == norm(title)) * .25 - delta / 40
                    matches.append((score, item))
                for _, item in sorted(matches, key=lambda pair: pair[0], reverse=True):
                    if item.get('syncedLyrics'):
                        return item['syncedLyrics']
                    plain = plain or item.get('plainLyrics')
        except (OSError, ValueError, TypeError, AttributeError):
            pass

    return plain

def main():
    if len(sys.argv) < 3:
        sys.exit(1)

    artist = sys.argv[1].strip()
    title = sys.argv[2].strip()

    if not title:
        sys.exit(1)

    duration = int(sys.argv[3]) if len(sys.argv) > 3 and sys.argv[3].isdigit() else 0
    raw_key = f"{artist.lower()} - {title.lower()}" + (f' @{duration}' if duration else '')
    h = hashlib.sha256(raw_key.encode('utf-8')).hexdigest()

    cache_dir = os.path.join(os.getenv('XDG_CACHE_HOME') or os.path.expanduser('~/.cache'), 'quickshell', 'lyrics')
    os.makedirs(cache_dir, exist_ok=True)
    target = os.path.join(cache_dir, f"{h}.lrc")

    if os.path.isfile(target) and os.path.getsize(target) > 0:
        with open(target, encoding='utf-8') as f:
            lyrics = f.read()
    else:
        if os.getenv('INK_OFFLINE') == '1':
            return
        lyrics = fetch_from_lrclib(artist, title, duration)
        if not lyrics:
            sys.exit(1)
        with tempfile.NamedTemporaryFile('w', dir=cache_dir, encoding='utf-8', delete=False) as f:
            f.write(lyrics)
        os.replace(f.name, target)
    print(lyrics if '--stdout' in sys.argv[3:] else target)

if __name__ == '__main__':
    main()
