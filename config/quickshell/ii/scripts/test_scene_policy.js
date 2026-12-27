const assert = require('node:assert/strict');
const vm = require('node:vm');
const policy = vm.createContext({});
vm.runInContext(require('node:fs').readFileSync(`${__dirname}/../services/ScenePolicy.js`, 'utf8'), policy);
const probe = (...args) => policy.activity('41 python3.14\n42 wf-recorder\n', () => args.join('\0'));
assert.deepEqual({...probe('/usr/bin/python3.14', '/opt/gamelayer.py', '--play')}, {game: true, recording: true});
assert.equal(probe('python', 'gamelayer.py').game, true);
for (const args of [['python', '-c', 'gamelayer.py'], ['python', 'editor.py', 'gamelayer.py'],
    ['bash', 'gamelayer.py'], ['python', 'gamelayer.py.bak'], ['python', '/tmp/notgamelayer.py']])
    assert.equal(probe(...args).game, false);
assert.equal(policy.activity('43 wf-recorder-x\n', () => 'wf-recorder').recording, false);
