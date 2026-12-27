const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const policy = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../services/AcIdlePolicy.js'), 'utf8'), policy);

const idleOnAc = [true, true, false, true, false];
assert.equal(policy.isIdleOnAc(...idleOnAc), true);
for (const i of idleOnAc.keys()) {
    const blocked = idleOnAc.slice();
    blocked[i] = !blocked[i];
    assert.equal(policy.isIdleOnAc(...blocked), false, `AC/idle guard ${i}`);
}

assert.equal(policy.isAllowed(true, true, false), true);
assert.equal(policy.isAllowed(false, true, false), false, 'hookless');
assert.equal(policy.isAllowed(true, false, false), false, 'no backend');
assert.equal(policy.isAllowed(true, true, true), false, 'degraded');

assert.equal(policy.canStart(true, true, 0, false), true);
assert.equal(policy.canStart(false, true, 0, false), false, 'disallowed');
assert.equal(policy.canStart(true, false, 0, false), false, 'not Balanced');
assert.equal(policy.canStart(true, true, 1, false), false, 'another hold');
assert.equal(policy.canStart(true, true, 0, true), false, 'already boosting');
console.log('AC-idle policy checks passed');
