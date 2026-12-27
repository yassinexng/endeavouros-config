import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from ink_settings import Store, encode, migrate, parse


SAMPLE = {'panelFamily': 'ii', 'bar': {'vertical': True, 'plugin': {'unknown': [1, None]}},
          'appearance': {'reduceMotion': True, 'fonts': {'main': '/tmp/ink-fixture/font'}},
          'apps': {'terminal': 'custom --flag "$HOME"'}, 'ai': {'extraModels': [{'token': 'private'}]},
          'extension': {'history': ['private'], 'password': 'private'}}


class Settings(unittest.TestCase):
    def setUp(self):
        base = Path('/tmp/inkshell-test')
        base.mkdir(mode=0o700, exist_ok=True)
        temp = tempfile.TemporaryDirectory(dir=base)
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        env = patch.dict(os.environ, {f'XDG_{key}_HOME': str(self.root / key)
                                     for key in ('CONFIG', 'STATE', 'CACHE')})
        env.start()
        self.addCleanup(env.stop)
        fixture = self.root / 'fixture'
        fixture.mkdir()
        (fixture / 'config.json').write_bytes(encode(SAMPLE))
        shutil.copytree(fixture, self.root / 'CONFIG/illogical-impulse')
        self.store = Store()
        self.path = self.store.path
        self.op = self.store.run

    def read(self):
        return parse(self.path.read_bytes())

    def test_studio(self):
        def edit(before, after):
            self.op('studio', encode(dict(before=before, after=after)))

        network = dict(id='button.network', type='button', version=1, enabled=True,
                       label='Network', icon='wifi', action='wifi')
        edit([], [network])
        with self.assertRaises(ValueError):
            edit([network], [dict(network, secondary='unknown')])
        moved = dict(network, secondary='bluetooth', group='end')
        edit([network], [moved])
        self.assertEqual(Store().run('sync', b'{}')['modules']['button.network'], moved)
        edit([moved], [])
        edit([], [moved])
        hidden = [moved, dict(id='bar', enabled=False)]
        edit([moved], hidden)
        with self.assertRaises(ValueError):
            edit([moved], [])
        edit(hidden, [moved, dict(id='bar', enabled=True)])
        self.assertTrue(self.op('sync', b'{}')['modules']['bar']['enabled'])

    def test_round_trip(self):
        self.assertTrue(self.op('sync', '{}')['values']['bar.vertical'])
        self.op('sync', '{"bar.vertical":false}')
        self.assertFalse(self.read()['bar']['vertical'])
        self.op('sync', '{"bar.vertical":true}')
        self.assertEqual(self.read(), {**SAMPLE, 'ink': {'version': 1}})

    def test_windows(self):
        settings = dict(borderWidth=0, rounding=24, gapsIn=0, gapsOut=64, resizeStep=20,
                        borderGrab=8, animationSpeed='fast', followMusic=False)
        self.op('sync', encode({'windows.' + key: value for key, value in settings.items()}))
        self.assertEqual(self.read()['windows'], settings)
        self.assertEqual(Store().run('sync', b'{}')['values']['windows.resizeStep'], 20)
        for key, value in dict(borderWidth=5, rounding=25, gapsIn=-1, gapsOut=65,
                               resizeStep=0, borderGrab=25, animationSpeed='instant', followMusic=1).items():
            with self.subTest(key=key), self.assertRaises(ValueError):
                self.op('stage', encode({'windows': {key: value}}))
        self.assertEqual(self.read()['windows'], settings)

    def test_invalid_preview(self):
        for invalid in ['{', '[]', '{"bar":null}', '{"bar":{"vertical":1}}', '{"bar":{"inkEdge":"diagonal"}}',
                        '{"ink":{"version":2}}', '{"bar":{"workspaces":{"shown":0}}}',
                        '{"ink":{"scenes":[{"id":"a"},{"id":"a"}]}}',
                        '{"ink":{"monitors":[{"id":"dp","module":"missing"}]}}']:
            with self.assertRaises(ValueError):
                self.op('stage', invalid)
        self.assertEqual(self.read(), SAMPLE)

    def test_interrupted(self):
        replace = os.replace

        def interrupt(src, dest):
            if dest == self.path:
                raise InterruptedError
            replace(src, dest)

        with patch('os.replace', interrupt), self.assertRaises(InterruptedError):
            self.op('sync', '{"bar.vertical":false}')
        self.assertEqual(self.path.read_bytes(), encode(SAMPLE))

    def test_preview_undo_restore(self):
        self.op('checkpoint')
        preview = self.op('stage', '{"bar":{"bottom":true}}')
        self.assertIn('bar.bottom', preview[0])
        self.assertEqual(self.read(), SAMPLE)
        self.op('save')
        self.assertTrue(self.read()['bar']['bottom'])
        self.op('sync', '{"bar.vertical":false}')
        self.op('undo')
        self.assertTrue(self.read()['bar']['bottom'] and self.read()['bar']['vertical'])
        self.path.write_bytes(b'{')
        self.op('restore')
        self.assertEqual(self.read(), migrate(SAMPLE))

    def test_portable(self):
        safe = self.op('export')
        self.assertEqual(safe, {'appearance': {'reduceMotion': True}, 'bar': {'vertical': True},
                                'ink': {'version': 1}})
        with self.assertRaisesRegex(ValueError, 'Unsupported features: .*apps'):
            self.op('import', encode(SAMPLE))
        self.op('import', encode(safe))
        self.op('sync', '{"bar.vertical":false}')
        with self.assertRaises(ValueError):
            self.op('save')

    def test_layers(self):
        self.path.with_name('hooks.json').write_bytes(encode({'apps': {'terminal': 'machine'}}))
        self.op('stage', encode({'ink': {'activeScene': 'quiet', 'modules': [{'id': 'bar'}],
            'performance': {'maxFps': 60}, 'adapters': [{'id': 'term', 'hook': 'apps.terminal'}],
            'actions': [{'id': 'run', 'module': 'bar', 'hook': 'apps.terminal'}],
            'monitors': [{'id': 'dp', 'barVisible': False}], 'scenes': [{'id': 'quiet',
            'settings': {'bar': {'vertical': False}, 'appearance': {'reduceMotion': False}}}]}}))
        self.op('save')
        result = self.op('sync', '{}')
        self.assertFalse(result['values']['bar.vertical'])
        self.assertTrue(result['values']['appearance.reduceMotion'])
        self.assertFalse(result['monitors']['dp']['barVisible'])
        self.assertEqual(result['values']['apps.terminal'], 'machine')
        self.assertEqual(self.read()['apps'], SAMPLE['apps'])

    def test_sync_protocol_and_recovery(self):
        command = [sys.executable, '-B', Path(__file__).with_name('ink_settings.py'), 'sync']

        def sync(request):
            result = subprocess.run(command, input=request, capture_output=True, check=True)
            return parse(result.stdout)

        self.assertFalse(sync(b'{"bar.vertical":false}\n')['values']['bar.vertical'])
        self.assertFalse(self.read()['bar']['vertical'])
        self.path.write_bytes(b'{')
        recovery = sync(b'{}\n')
        self.assertTrue(recovery['recovery'])
        self.assertEqual(recovery['values']['panelFamily'], 'ii')
        self.assertTrue(recovery['values']['bar.vertical'])
        self.assertEqual(recovery['values']['bar.screenList'], [])
        self.assertFalse(recovery['values']['bar.autoHide.enable'])
        self.assertEqual(self.path.read_bytes(), b'{')
        self.op('recover')
        self.assertTrue(self.read()['bar']['vertical'])
        self.assertEqual((self.store.state / 'before-recovery.json').read_bytes(), b'{')


if __name__ == '__main__':
    unittest.main()
