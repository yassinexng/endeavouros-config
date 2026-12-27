"""On-demand Wallhaven browser for the Ink picker. No API key required."""
import json
import os
from pathlib import Path
import re
import sys
import tempfile
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import build_opener, HTTPRedirectHandler, Request


class Direct(HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def get(url, limit):
    req = Request(url, headers={'User-Agent': 'InkDesktop/1.0'})
    with build_opener(Direct).open(req, timeout=18) as response:
        data = response.read(limit + 1)
        if len(data) > limit:
            raise ValueError('File exceeds the download limit')
        return data


COLORS = '660000 990000 cc0000 cc3333 ea4c88 993399 663399 333399 0066cc 0099cc 66cccc 77cc33 669900 336600 666600 999900 cccc33 ffff00 ffcc33 ff9900 ff6600 cc6633 996633 663300 000000 999999 cccccc ffffff 424153'.split()


def closest(color):
    rgb = bytes.fromhex(color.lstrip('#'))
    return min(COLORS, key=lambda c: sum((a-b)**2 for a,b in zip(rgb,bytes.fromhex(c))))


def search(query, page, color):
    args = dict(q=query.strip()[:100], page=max(1, int(page)), categories='100',
                purity='100', atleast='1920x1080', ratios='16x9', sorting='toplist')
    if color:
        args['colors'] = closest(color)
    results = json.loads(get('https://wallhaven.cc/api/v1/search?' + urlencode(args), 2_000_000))
    items = []
    for item in results['data']:
        uid = item['id']
        if not re.fullmatch('[a-z0-9]{6}', uid) or item.get('purity') != 'sfw':
            continue
        ext = {'image/jpeg':'jpg', 'image/png':'png'}.get(item.get('file_type'))
        if not ext or item.get('file_size', 0) > 24000000:
            continue
        items.append(dict(uid=uid, ext=ext, resolution=item['resolution'], color=item['colors'][0],
                          thumb=f'https://th.wallhaven.cc/lg/{uid[:2]}/{uid}.jpg'))
    return dict(items=items, pages=results['meta']['last_page'])


def download(uid, ext):
    from io import BytesIO
    from PIL import Image
    if not re.fullmatch('[a-z0-9]{6}', uid) or ext not in ('jpg','png'):
        raise ValueError('Invalid wallpaper')
    folder = Path.home() / 'Pictures/Ink'
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / f'wallhaven-{uid}.jpg'
    if target.is_symlink():
        raise ValueError('Unexpected file link')
    if not target.exists():
        data = get(f'https://w.wallhaven.cc/full/{uid[:2]}/wallhaven-{uid}.{ext}', 24000000)
        with Image.open(BytesIO(data), formats=['JPEG', 'PNG']) as image:
            if image.width * image.height > 36000000:
                raise ValueError('Image too large')
            image.thumbnail((3840, 2160), Image.Resampling.LANCZOS)
            with tempfile.NamedTemporaryFile(dir=folder) as tmp:
                image.convert('RGB').save(tmp, 'JPEG', quality=95, subsampling=0)
                tmp.flush()
                os.link(tmp.name, target)
    return dict(path=str(target))


if __name__ == '__main__':
    try:
        action, *args = sys.argv[1:]
        result = {'search': search, 'get': download}[action](*args)
    except HTTPError as e:
        result = {'error': 'Rate limit reached. Try again in a minute.' if e.code == 429 else f'Wallhaven returned HTTP {e.code}.'}
    except ImportError:
        result = {'error': 'Install python-pillow to save images.'}
    except Exception:
        result = {'error': 'Could not load this request. Check your connection or try another image.'}
    print(json.dumps(result))
