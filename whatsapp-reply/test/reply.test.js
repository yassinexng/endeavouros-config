const { test } = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const { selectors: s, attemptReply } = require('../selectors');

function mock(titles, draft = '') {
  const sent = [];
  const editor = {
    textContent: draft, get innerText() { return this.textContent; },
    querySelector: () => null, focus() { doc.activeElement = this; }
  };
  const button = {
    closest: () => button, getAttribute: () => null,
    click: () => { sent.push(editor.textContent); editor.textContent = ''; }
  };
  const header = { querySelector: () => null, querySelectorAll: () => titles.map(t => ({ childNodes: [{ nodeType: 3, data: t }], getAttribute: () => t })) };
  const nodes = { [s.header]: [header], [s.composer]: [editor], [s.send]: [button] };
  const doc = {
    querySelectorAll: key => nodes[key], querySelector: key => nodes[key][0], getSelection: () => ({ collapse() {} }),
    execCommand(cmd, _, text) { editor.textContent += text; return true; }
  };
  return { sent, doc, editor, nodes, reply: () => attemptReply(doc, 'Ada', 'yes', Date.now() + 160) };
}

test('right chat sends once after the send control renders', async () => {
  const m = mock(['Ada']);
  const button = m.nodes[s.send].pop();
  setTimeout(() => m.nodes[s.send].push(button), 10);
  assert.equal(await m.reply(), '');
  assert.deepEqual(m.sent, ['yes']);
});

test('a status line, invisible marks and spacing do not hide the right chat', async () => {
  const m = mock(['\u200eAda ', 'online']);
  assert.equal(await m.reply(), '');
  assert.deepEqual(m.sent, ['yes']);
});

test('a send that leaves the text in place is reported', async () => {
  const m = mock(['Ada']);
  m.nodes[s.send][0].click = () => {};
  assert.equal(await m.reply(), 'WhatsApp did not take the message');
});

for (const [name, titles, draft = ''] of [
  ['wrong chat', ['Grace']], ['not exact', ['Ada B']], ['timeout', []],
  ['name only in the status line', ['Grace', 'Ada']], ['draft', ['Ada'], 'mine'], ['spaces', ['Ada'], ' ']
]) test(name, async () => {
  const m = mock(titles, draft);
  assert.notEqual(await m.reply(), '');
  assert.deepEqual(m.sent, []);
  assert.equal(m.editor.textContent, draft);
});

test('switch or edit after insertion aborts without erasing anything', async () => {
  const titles = ['Ada'];
  const m = mock(titles);
  const switched = m.reply();
  titles[0] = 'Grace';
  assert.equal(await switched, 'the chat changed');
  const other = mock(['Ada']);
  const edited = other.reply();
  other.editor.textContent += '!';
  assert.equal(await edited, 'the message box changed');
  assert.deepEqual([...m.sent, ...other.sent], []);
  assert.equal(other.editor.textContent, 'yes!');
});

function worker(closed = false) {
  const listeners = {}, errors = [], routed = [];
  const self = {
    registration: { showNotification: (title, { body }) => errors.push([title, body]) },
    addEventListener: (type, fn) => { listeners[type] = fn; }
  };
  const chrome = {
    runtime: { onMessage: { addListener() {} } }, windows: { update() {} },
    storage: { local: { get: defaults => defaults } },
    tabs: {
      update() { if (closed) throw Error('tab gone'); return { windowId: 1 }; },
      sendMessage(tab, msg, opts) { routed.push([tab, opts.documentId, msg.text]); return { why: '' }; }
    }
  };
  vm.runInNewContext(fs.readFileSync(require.resolve('../background'), 'utf8'), { chrome, self, setTimeout, clearTimeout });
  const notification = { data: { id: 'i', tabId: 8, documentId: 'd' }, title: 'Ada', close() {} };
  const click = () => new Promise(resolve => listeners.notificationclick({
    action: 'reply', reply: 'yes', notification, waitUntil: resolve
  }));
  return { click, errors, routed };
}

test('duplicate id is consumed before asynchronous routing', async () => {
  const w = worker();
  await Promise.all([w.click(), w.click()]);
  assert.deepEqual(w.routed, [[8, 'd', 'yes']]);
  assert.deepEqual(w.errors, []);
});

test('closed tab retains the unsent text and never routes to another tab', async () => {
  const w = worker(true);
  await w.click();
  assert.deepEqual(w.errors, [['Not sent', 'yes\nReason: WhatsApp was reloaded or closed']]);
  assert.deepEqual(w.routed, []);
});
