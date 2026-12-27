import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

from ink_theme_adapter import ADAPTERS


class ThemeAdapterTest(unittest.TestCase):
    def test_switch_back_and_remove_without_touching_personal_settings(self):
        scripts = Path(__file__).resolve().parent
        with tempfile.TemporaryDirectory(dir=os.environ.get('XDG_STATE_HOME') or None) as temp:
            root = Path(temp)
            personal = root / 'personal.conf'
            personal.write_text('owner settings\n')
            snapshot = root / 'palette.json'
            palette = dict(background='#161616', surface='#2a2a2a', text='#dde1e6',
                           accent='#08bdba', focus='#be95ff', muted='#c6c6c6',
                           radius=13, gapIn=6, gapOut=12)

            def run(operation, adapter, path, *args, success=True):
                result = subprocess.run(['sh', scripts / f'{operation}-theme.sh',
                                         'adapter', adapter, path, *args], capture_output=True)
                self.assertEqual(result.returncode == 0, success, result.stderr.decode())

            for name in ADAPTERS:
                with self.subTest(adapter=name):
                    original, alternate = root / name, root / f'{name}-second'
                    snapshot.write_text(json.dumps(palette))
                    run('apply', name, original, '--palette', snapshot)
                    fragment, = (p for p in original.iterdir() if not p.name.startswith('.'))
                    before = fragment.read_bytes()
                    snapshot.write_text(json.dumps(palette | dict(text='#ffffff', focus='#eeeeee')))
                    run('apply', name, alternate, '--palette', snapshot)
                    self.assertNotEqual((alternate / fragment.name).read_bytes(), before)
                    run('apply', name, original, '--palette', snapshot, success=False)
                    run('revert', name, alternate)
                    self.assertEqual(fragment.read_bytes(), before)
                    fragment.write_bytes(before + b'personal edit')
                    run('revert', name, original, success=False)
                    self.assertEqual(fragment.read_bytes(), before + b'personal edit')
                    fragment.write_bytes(before)
                    unrelated = original / 'personal.conf'
                    unrelated.write_bytes(personal.read_bytes())
                    run('revert', name, original)
                    self.assertEqual(list(original.iterdir()), [unrelated])
                    self.assertEqual(unrelated.read_text(), 'owner settings\n')
            self.assertEqual(personal.read_text(), 'owner settings\n')


if __name__ == '__main__':
    unittest.main()
