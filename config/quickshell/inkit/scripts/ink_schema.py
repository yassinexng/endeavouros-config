"""Validation and projections of the existing Config.qml settings tree."""
import json
import re
from pathlib import Path


def require(condition):
    if not condition:
        raise ValueError('Invalid setting or unsupported schema')


def parse(text):
    def unique(pairs):
        obj = dict(pairs)
        require(len(obj) == len(pairs))
        return obj
    obj = json.loads(text, object_pairs_hook=unique)
    require(isinstance(obj, dict))
    json.dumps(obj, allow_nan=False)
    return obj


def adapter_fields():
    # One declaration per line, nested JsonObjects. Never evaluate QML defaults.
    source = Path(__file__).resolve().parents[1] / 'modules/common/Config.qml'
    body = source.read_text().split('id: configOptionsJsonAdapter', 1)[1]
    stack, fields = [], {}
    for indent, kind, name in re.findall(r'^([ ]*)property (\S+) (\w+):', body, re.M):
        while stack and stack[-1][0] >= len(indent):
            stack.pop()
        if kind == 'JsonObject':
            stack.append((len(indent), name))
        else:
            fields['.'.join([key for _, key in stack] + [name])] = kind
    require('bar.vertical' in fields and 'apps.terminal' in fields)
    return fields


FIELDS = adapter_fields()
BOUNDS = {'bar.workspaces.shown': (1, 100), 'bar.cornerStyle': (0, 2),
          'windows.borderWidth': (0, 4), 'windows.rounding': (0, 24),
          'windows.gapsIn': (0, 32), 'windows.gapsOut': (0, 64),
          'windows.resizeStep': (2, 100), 'windows.borderGrab': (0, 24),
          'appearance.fakeScreenRounding': (0, 2), 'overview.rows': (1, 100),
          'overview.columns': (1, 100), 'overview.scale': (0.01, 1),
          'ink.performance.maxFps': (1, 240), 'policies.ai': (0, 2), 'policies.weeb': (0, 2),
          'battery.low': (0, 100), 'battery.critical': (0, 100), 'battery.full': (0, 101),
          'bar.rgb.borderWidth': (0, 100), 'bar.autoHide.hoverRegionWidth': (0, 1000)}
PORTABLE = {'appearance.reduceMotion', 'appearance.lyricsPanel', 'appearance.fakeScreenRounding',
            'appearance.transparency.enable', 'appearance.transparency.backgroundTransparency',
            'appearance.transparency.contentTransparency', 'bar.vertical', 'bar.bottom',
            'bar.workspaces.shown', 'bar.cornerStyle', 'bar.autoHide.enable', 'dock.enable',
            'ink.performance.maxFps'}
RECOVERY = {'panelFamily': 'ii', 'bar': {'vertical': True, 'screenList': [],
            'autoHide': {'enable': False}}, 'appearance': {'reduceMotion': True},
            'dock': {'enable': False}}


def merge(base, patch):
    result = base.copy()
    for key, value in patch.items():
        if isinstance(value, dict) and isinstance(base.get(key), dict):
            value = merge(base[key], value)
        result[key] = value
    return result


def project(data, fields):
    result = {}
    for path in sorted(fields):
        value = data
        for key in path.split('.'):
            require(isinstance(value, dict))
            if key not in value:
                break
            value = value[key]
        else:
            kind = FIELDS.get(path, 'int')
            if kind.startswith('list'):
                require(isinstance(value, list))
                require(kind == 'list<var>' or all(isinstance(x, str) for x in value))
            else:
                require(type(value) in {'string': (str,), 'bool': (bool,), 'int': (int,),
                                        'real': (int, float)}[kind])
            if kind == 'int':
                require(-2**31 <= value < 2**31)
            if path.endswith('WarningThreshold'):
                require(0 <= value <= 100)
            if path in BOUNDS:
                low, high = BOUNDS[path]
                require(low <= value <= high)
            if path.lower().endswith(('opacity', 'transparency')) and kind == 'real':
                require(0 <= value <= 1)
            if path == 'panelFamily':
                require(value in ('ii', 'waffle'))
            if path == 'windows.animationSpeed':
                require(value in ('calm', 'normal', 'fast'))
            if path == 'bar.inkEdge':
                require(value in ('left', 'right', 'top', 'bottom'))
            if path.startswith('bar.controls.'):
                require(value in ('start', 'center', 'end', 'hidden'))
            result[path] = value
    return result


def expand(flat):
    tree = {}
    for path, value in flat.items():
        keys = path.split('.')
        node = tree
        for key in keys[:-1]:
            node = node.setdefault(key, {})
        node[keys[-1]] = value
    return tree


def records(ink, name):
    items = ink.get(name, [])
    require(isinstance(items, list))
    result = {}
    for item in items:
        require(isinstance(item, dict))
        key = item.get('id')
        require(isinstance(key, str) and key.strip() and key not in result)
        result[key] = item
    return result


def migrate(data):
    ink = data.get('ink', {})
    require(isinstance(ink, dict))
    version = ink.get('version', 1)
    require(type(version) is int and version == 1)
    project(data, set(FIELDS) | PORTABLE)
    scenes = records(ink, 'scenes')
    active = ink.get('activeScene', '')
    require(isinstance(active, str) and (not active or active in scenes))
    for scene in scenes.values():
        project(scene.get('settings', {}), FIELDS)
    modules = records(ink, 'modules')
    for module in modules.values():
        require(type(module.get('enabled', True)) is bool)
        if module.get('type') == 'button':
            require(module['id'].startswith('button.') and module['id'][7:].strip())
            require(type(module.get('version')) is int and module['version'] == 1)
            require(module.get('action') in ('wifi', 'bluetooth'))
            require(module.get('secondary', 'sidebar') in ('sidebar', 'bluetooth'))
            require(module.get('group', 'center') in ('center', 'end'))
            for name in ('label', 'icon'):
                require(isinstance(module.get(name), str) and module[name].strip())
        else:
            require(module['id'] in ('bar', 'dock', 'background', 'overview'))
    for name in ('actions', 'adapters', 'monitors'):
        for item in records(ink, name).values():
            if name == 'monitors':
                require(type(item.get('barVisible', True)) is bool)
            else:
                require(isinstance(item.get('hook'), str) and item['hook'] in FIELDS)
                require(item['hook'].startswith('apps.'))
            if 'module' in item:
                require(isinstance(item['module'], str) and item['module'] in modules)
    return merge(data, {'ink': {'version': 1}})


def resolve(data, local):
    ink = data['ink']
    scene = records(ink, 'scenes').get(ink.get('activeScene'), {})
    values = project(merge(data, scene.get('settings', {})), FIELDS)
    # Accessibility is a user preference, never a scene preference.
    values['appearance.reduceMotion'] = data.get('appearance', {}).get('reduceMotion', False)
    values.update(project(local, [key for key in FIELDS if key.startswith('apps.')]))
    return dict(values=values, fields=list(FIELDS), monitors=records(ink, 'monitors'),
                modules=records(ink, 'modules'))


def portable(data):
    return merge(expand(project(data, PORTABLE)), {'ink': {'version': 1}})


def unsupported(data, prefix=''):
    """Report known feature names only, never arbitrary keys from imports."""
    allowed = PORTABLE | {'ink.version'}
    known = set(FIELDS) | {'ink.' + name for name in
                           ('scenes', 'actions', 'adapters', 'monitors', 'modules', 'activeScene')}
    problems = set()
    for key, value in data.items():
        path = prefix + key
        if '.' in key:
            problems.add('unknown extension')
        elif path in allowed:
            continue
        elif isinstance(value, dict) and any(k.startswith(path + '.') for k in allowed):
            problems.update(unsupported(value, path + '.'))
        elif path in known or any(k.startswith(path + '.') for k in known):
            problems.add(path)
        else:
            problems.add('unknown extension')
    return problems
