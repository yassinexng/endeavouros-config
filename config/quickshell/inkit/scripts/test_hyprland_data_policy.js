const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const policy = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../services/HyprlandDataPolicy.js'), 'utf8'), policy);

for (const name of ["windowtitle", "activewindow", "openlayer", "closelayer", "screencast", "submap", "activelayout"])
    assert.equal(policy.actionFor(name, "abc", "abc"), "ignore", `ignored ${name}`);

assert.equal(policy.actionFor("windowtitlev2", "abc123", ""), "title");
assert.deepEqual({...policy.windowTitleUpdate(["abc123", "vim — file.txt"])}, {address: "0xabc123", title: "vim — file.txt"});
assert.deepEqual({...policy.windowTitleUpdate(["0xabc123", "x"])}, {address: "0xabc123", title: "x"});
assert.equal(policy.windowTitleUpdate(["abc123"]), null);
assert.equal(policy.windowTitleUpdate(null), null);

assert.equal(policy.actionFor("activewindowv2", "def456", "abc123"), "refresh");
assert.equal(policy.actionFor("activewindowv2", "0xdef456", "def456"), "ignore");
assert.equal(policy.actionFor("activewindowv2", "", ""), "ignore");
assert.equal(policy.actionFor("activewindowv2", "", "abc123"), "refresh");
assert.equal(policy.actionFor("workspace", "", ""), "coalesce");
assert.equal(policy.actionFor("openwindowv2", "abc", ""), "coalesce");

assert.equal(policy.shouldSchedule(false), true);
assert.equal(policy.shouldSchedule(true), false);
assert.equal(policy.queueOrStart(true), "queue");
assert.equal(policy.queueOrStart(false), "start");
assert.equal(policy.shouldRerun(false, true), true);
assert.equal(policy.shouldRerun(true, true), false);
assert.equal(policy.shouldRerun(false, false), false);

console.log('HyprlandData policy checks passed');
