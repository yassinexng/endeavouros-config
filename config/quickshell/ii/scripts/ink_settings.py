"""Inkit Time Machine. Config.qml uses the same transaction as the CLI."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile

from ink_schema import (FIELDS, RECOVERY, expand, merge, migrate, parse, portable,
                        require, resolve, unsupported)


def atomic(path, data):
    temp = tempfile.NamedTemporaryFile(dir=path.parent, delete=False)
    try:
        with temp:
            temp.write(data)
            temp.flush()
            os.fsync(temp.fileno())
        os.replace(temp.name, path)
        directory = os.open(path.parent, os.O_DIRECTORY)
        try:
            os.fsync(directory)
        finally:
            os.close(directory)
    finally:
        Path(temp.name).unlink(missing_ok=True)


def encode(obj):
    return (json.dumps(obj, indent=2, allow_nan=False) + '\n').encode()


def differences(old, new, prefix=''):
    for key in sorted(new):
        value = new[key]
        if isinstance(value, dict) and isinstance(old.get(key, {}), dict):
            yield from differences(old.get(key, {}), value, prefix + key + '.')
        elif key not in old or old[key] != value:
            # Never print commands, credentials, array contents or unknown names.
            path = prefix + key
            if path in FIELDS and type(value) in (bool, float, int) and '.' not in key:
                yield f'{path}: {old.get(key, "default")} -> {value}'
            else:
                yield (path if path in FIELDS else 'extension') + ': changed'


class Store:
    def __init__(self):
        home = Path.home()
        config = Path(os.getenv('XDG_CONFIG_HOME') or home / '.config') / 'illogical-impulse'
        self.path = config / 'config.json'
        self.state = Path(os.getenv('XDG_STATE_HOME') or home / '.local/state') / 'inkshell'
        self.state.mkdir(parents=True, exist_ok=True, mode=0o700)
        config.mkdir(parents=True, exist_ok=True, mode=0o700)

    def run(self, action, payload=None):
        with (self.state / 'lock').open('a') as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            return self.transaction(action, payload)

    def transaction(self, action, payload):
        undo = self.state / 'undo.json'
        good = self.state / 'good.json'
        stage = self.state / 'stage.json'
        raw = self.path.read_bytes() if self.path.exists() else b'{}'
        revision = hashlib.sha256(raw).hexdigest()
        # Preserve malformed text for repair; recover empty or binary-damaged profiles.
        try:
            damaged = not raw.strip() or b'\x00' in raw[:4] and not raw.startswith((b'\xff\xfe', b'\xfe\xff'))
            raw.decode('utf-8')
        except UnicodeDecodeError:
            damaged = True
        if action == 'sync' and damaged:
            for saved in (undo, good):
                if not saved.is_file():
                    continue
                try:
                    restored = migrate(parse(saved.read_bytes()))
                except ValueError:
                    continue
                if self.path.read_bytes() != raw:
                    raise ValueError('Settings changed during recovery')
                if raw:
                    atomic(self.state / ('damaged-' + revision + '.bak'), raw)
                raw = encode(restored)
                atomic(self.path, raw)
                break
        if action in ('restore', 'undo', 'recover'):
            if action == 'recover':
                try:
                    original = migrate(parse(raw))
                except ValueError:
                    original = {}
                candidate = migrate(merge(original, merge(RECOVERY, {'ink': {
                    'activeScene': '', 'monitors': [], 'modules': [
                        {'id': key, 'enabled': key == 'bar'}
                        for key in ('bar', 'background', 'dock', 'overview')]}})))
            else:
                source = good if action == 'restore' else undo
                candidate = migrate(parse(source.read_bytes()))
            atomic(self.state / 'before-recovery.json', raw)
            atomic(self.path, encode(candidate))
            return 'Restored'

        current = migrate(parse(raw))
        if action == 'export':
            return portable(current)
        if action == 'checkpoint':
            atomic(good, encode(current))
            return 'Checkpoint saved'
        if action in ('stage', 'import'):
            patch = parse(payload)
            if action == 'import':
                problems = unsupported(patch)
                if problems:
                    raise ValueError('Unsupported features: ' + ', '.join(sorted(problems)))
                patch = portable(migrate(patch))
            candidate = migrate(merge(current, patch))
            preview = list(differences(current, candidate))
            atomic(stage, encode(dict(base=revision, candidate=candidate)))
            return preview
        if action == 'save':
            pending = parse(stage.read_bytes())
            require(pending.get('base') == revision)
            require(isinstance(pending.get('candidate'), dict))
            candidate = migrate(pending['candidate'])
        elif action == 'studio':
            edit = parse(payload)
            require(edit['before'] == current['ink'].get('modules', []))
            candidate = migrate(merge(current, {'ink': {'modules': edit['after']}}))
            result = 'Saved'
        elif action == 'sync':
            edits = parse(payload)
            require(edits.keys() <= FIELDS.keys())
            candidate = migrate(merge(current, expand(edits)))
            hooks = self.path.with_name('hooks.json')
            result = resolve(candidate, parse(hooks.read_bytes()) if hooks.exists() else {})
        else:
            raise ValueError('Unknown operation')

        if candidate != current or not self.path.exists():
            atomic(undo, encode(current))
            if not good.exists():
                atomic(good, encode(current))
            atomic(self.path, encode(candidate))
        if action == 'save':
            stage.unlink()
            return 'Saved'
        return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['stage', 'import', 'save', 'undo', 'checkpoint',
                                           'restore', 'recover', 'export', 'sync', 'studio'])
    parser.add_argument('file', nargs='?', type=Path)
    args = parser.parse_args()
    try:
        payload = None
        if args.action in ('sync', 'studio'):
            require(not sys.stdout.isatty())
            payload = sys.stdin.buffer.readline()
        elif args.action in ('stage', 'import'):
            require(args.file is not None)
            payload = args.file.read_bytes()
        result = Store().run(args.action, payload)
        print(json.dumps(result))
    except (ValueError, OSError, RecursionError, KeyError) as error:
        if args.action == 'sync':
            print(json.dumps(dict(resolve(migrate(RECOVERY), {}), recovery=True)))
        elif str(error).startswith('Unsupported features: '):
            sys.exit(str(error))
        else:
            sys.exit('Settings rejected. Check JSON, version, permissions and staged revision.')


if __name__ == '__main__':
    main()
