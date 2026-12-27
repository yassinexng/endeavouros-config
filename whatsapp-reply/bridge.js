// Isolated world, one map per document. Entries are capabilities for opening
// the original notification, not a history of notifications or replies.
(() => {
  const origin = 'https://web.whatsapp.com';
  const entries = new Map();
  let busy = false;

  async function applyLook() {
    const prefs = await chrome.storage.local.get({ look: true, reducedMotion: true });
    document.documentElement.toggleAttribute('data-wa-look', prefs.look);
    document.documentElement.toggleAttribute('data-wa-reduced', prefs.reducedMotion);
  }
  if (document.documentElement) applyLook();
  else document.addEventListener('DOMContentLoaded', applyLook, { once: true });
  chrome.storage.local.onChanged.addListener(applyLook);

  window.addEventListener('message', async ({ origin: from, source, data, ports }) => {
    if (from !== origin || source !== window || data?.type !== 'wa-reply:show' || ports.length !== 1) return;
    const { title, body, icon, tag, registration } = data;
    const [port] = ports;
    if (![title, body, icon, tag].every(v => typeof v === 'string') ||
        (icon && !icon.startsWith('data:image/'))) return;
    const id = crypto.randomUUID();
    const entry = { port, title, registration };
    entries.set(id, entry);
    let cancelled = false;
    function cancel() {
      cancelled = true;
      entries.delete(id);
      chrome.runtime.sendMessage({ type: 'close', id }).catch(() => {});
    }
    port.onmessage = event => { if (event.data === 'close') cancel(); };
    try {
      const ok = await chrome.runtime.sendMessage({ type: 'show', id, title, body, icon, tag });
      if (cancelled && ok) return cancel();
      if (ok) return port.postMessage('show');
    } catch { /* disconnected extension: use the site's implementation */ }
    entries.delete(id);
    port.postMessage('fallback');
  });

  async function open(entry, text, deadline) {
    const { port, title, registration } = entry;
    const opened = await new Promise(resolve => {
      const timer = setTimeout(() => resolve(false), Math.max(0, deadline - Date.now()));
      port.onmessage = ({ data }) => {
        clearTimeout(timer);
        resolve(data === 'opened');
      };
      port.postMessage('open');
    });
    if (!opened || Date.now() >= deadline) return 'WhatsApp did not open the chat';
    if (registration && !chat.openRow(document, title)) return 'chat not found in the list';
    if (!text) return '';
    const why = await chat.attemptReply(document, title, text, deadline);
    if (why) await chrome.storage.local.set({ lastFailure: { why, registration, at: Date.now(), ...chat.outline(document) } });
    return why;
  }

  chrome.runtime.onMessage.addListener((msg, sender, respond) => {
    if (sender.id !== chrome.runtime.id || sender.tab) return;
    const entry = entries.get(msg.id);
    if (!entry) return respond(false);
    entries.delete(msg.id); // consume before yielding, even if the worker restarts
    if (msg.type !== 'click' || entry.title !== msg.title || busy || Date.now() >= msg.deadline) {
      entry.port.postMessage('close');
      respond(false);
      return;
    }
    busy = true;
    open(entry, msg.text, msg.deadline).catch(() => 'unexpected error').then(why => {
      busy = false;
      respond({ why });
    });
    return true;
  });
})();
