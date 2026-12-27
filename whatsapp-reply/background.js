'use strict';
const origin = 'https://web.whatsapp.com';
const actions = [{ action: 'reply', type: 'text', title: 'Reply', placeholder: 'Reply' }];

function route({ tabId, documentId, id }, msg) {
  return chrome.tabs.sendMessage(tabId, { ...msg, id }, { documentId });
}

async function handle(msg, sender) {
  const { type, id, title, body, icon, tag } = msg;
  const data = { tabId: sender.tab.id, documentId: sender.documentId, id };
  if (!data.documentId || typeof id !== 'string') return false;
  if (type === 'close') {
    for (const n of await self.registration.getNotifications()) {
      if (n.data?.id === id && n.data.documentId === data.documentId) n.close();
    }
    return true;
  }
  if (type !== 'show' || (icon && !icon.startsWith('data:image/'))) return false;
  if (!(await chrome.storage.local.get({ desktopReply: true })).desktopReply) return false;
  const replaced = tag ? await self.registration.getNotifications({ tag }) : [];
  await self.registration.showNotification(title, { body, icon, tag, actions, data });
  for (const old of replaced) {
    if (old.data?.id) route(old.data, { type: 'close' }).catch(() => {});
  }
  return true;
}

chrome.runtime.onMessage.addListener((msg, sender, respond) => {
  if (sender.id !== chrome.runtime.id || sender.origin !== origin || sender.frameId !== 0 || !sender.tab) return;
  handle(msg, sender).then(respond, () => respond(false));
  return true;
});

self.addEventListener('notificationclose', event => {
  const data = event.notification.data;
  if (data?.id) event.waitUntil(route(data, { type: 'close' }).catch(() => {}));
});

// No routing table in the worker: the browser returns the document identity
// with the notification, including on a cold start.
const handled = new Set();
async function clicked(event) {
  const { data, title } = event.notification;
  // Brave/Linux passes NotificationReplied with action === '' and a reply.
  const text = typeof event.reply === 'string' ? event.reply : '';
  event.notification.close();
  if (!data?.id || handled.has(data.id)) return;
  handled.add(data.id);
  if (handled.size > 1024) handled.delete(handled.values().next().value);
  let why = 'WhatsApp was reloaded or closed';
  let timer;
  try {
    const tab = await chrome.tabs.update(data.tabId, { active: true });
    await chrome.windows.update(tab.windowId, { focused: true });
    const { desktopReply } = await chrome.storage.local.get({ desktopReply: true });
    const deadline = Date.now() + 9000;
    const result = await Promise.race([
      route(data, { type: 'click', title, text: desktopReply ? text : '', deadline }),
      new Promise(resolve => { timer = setTimeout(() => resolve({ why: 'WhatsApp took too long' }), 13000); })
    ]);
    if (result) why = desktopReply ? result.why : 'desktop replies are turned off';
  } catch { /* closed tab, navigated document or disconnected content script */ }
  clearTimeout(timer);
  if (why && text) await self.registration.showNotification('Not sent', { body: `${text}\nReason: ${why}` });
}

self.addEventListener('notificationclick', event => event.waitUntil(clicked(event)));
