// Isolated world only. Never look for a send control outside the open chat.
const chat = (() => {
  const selectors = {
    header: '#main header',
    // Query all alternatives together: a stale title and a new fallback title
    // during navigation must not be interpreted as a single heading.
    title: '[data-testid="conversation-info-header-chat-title"], span[title], span[dir="auto"]',
    composer: [
      '#main footer [contenteditable="true"]',
      '#main footer textarea',
      '#main [data-testid="conversation-compose-box-input"][contenteditable="true"]',
      '#main [contenteditable="true"][data-tab="10"]'
    ].join(','),
    richDraft: 'img, video, audio, [contenteditable="false"], br:not(:only-child)',
    send: '#main footer :is([data-icon*="send"], [data-testid*="send"], button[aria-label="Send"], button[aria-label="Envoyer"])',
    button: 'button, [role="button"]',
    chatRows: '#pane-side :is([role="row"], [role="listitem"]) span[dir="auto"][title]'
  };

  // Emoji are images in titles, and names can carry invisible direction marks.
  const clean = text => text.normalize('NFC').replace(/[\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufe0f]/g, '').replace(/\s+/g, ' ').trim();
  function textOf(node) {
    if (node.nodeType === 3) return node.data;
    if (node.nodeName === 'IMG') return node.getAttribute('data-plain-text') ?? node.alt ?? '';
    return [...node.childNodes].map(textOf).join('');
  }
  function titleOf(el) {
    if (el.checkVisibility?.({ visibilityProperty: true, opacityProperty: true }) === false) return null;
    const shown = clean(textOf(el));
    const title = el.getAttribute('title');
    return shown && (title === null || clean(title) === shown) ? shown : null;
  }

  // Registration.showNotification has no onclick. Only open a unique exact row.
  function openRow(doc, title) {
    const rows = [...doc.querySelectorAll(selectors.chatRows)].filter(el => titleOf(el) === clean(title));
    if (rows.length !== 1) return false;
    // The list opens a chat on mouse down, not on a bare click.
    const view = doc.defaultView;
    for (const type of ['mousedown', 'mouseup', 'click']) {
      rows[0].dispatchEvent(new view.MouseEvent(type, { bubbles: true, cancelable: true, button: 0, view }));
    }
    return true;
  }

  function headerTitle(doc) {
    const headers = doc.querySelectorAll(selectors.header);
    if (headers.length !== 1) return headers.length ? null : undefined;
    // The chat name comes first; "online" or the member list follows it.
    const named = headers[0].querySelector('[data-testid="conversation-info-header-chat-title"]');
    const titles = named ? [named] : [...headers[0].querySelectorAll(selectors.title)];
    if (!titles.length) return undefined;
    return titleOf(titles[0]);
  }

  function content(el) {
    if (el.tagName === 'TEXTAREA') return el.value;
    if (el.querySelector(selectors.richDraft)) return null;
    // A single placeholder <br> in an empty editor renders as a newline.
    if (!el.textContent && (el.innerText === '\n' || !el.innerText)) return '';
    return el.innerText === el.textContent ? el.textContent : null;
  }

  function insert(doc, el, text) {
    if (el.tagName === 'TEXTAREA') {
      const proto = doc.defaultView.HTMLTextAreaElement.prototype;
      Object.getOwnPropertyDescriptor(proto, 'value').set.call(el, text);
      el.dispatchEvent(new InputEvent('input', { bubbles: true, inputType: 'insertText', data: text }));
      return true;
    }
    // Start inside the empty paragraph, not between the paragraph and editor.
    let caret = el;
    while (caret.firstElementChild && caret.firstElementChild.tagName !== 'BR') caret = caret.firstElementChild;
    doc.getSelection().collapse(caret, 0);
    return doc.execCommand('insertText', false, text);
  }

  // Page structure only: tag names, test ids and icon names. Never text.
  function outline(doc) {
    const ids = root => root ? [...root.querySelectorAll('[data-testid],[data-icon],[contenteditable]')].slice(0, 40)
      .map(el => [el.localName, el.dataset.testid, el.dataset.icon, el.getAttribute('contenteditable') && 'editable'].filter(Boolean).join(':')) : null;
    return {
      headers: doc.querySelectorAll(selectors.header).length,
      titles: doc.querySelector(selectors.header)?.querySelectorAll(selectors.title).length ?? 0,
      composers: doc.querySelectorAll(selectors.composer).length,
      header: ids(doc.querySelector(selectors.header)), footer: ids(doc.querySelector('#main footer'))
    };
  }

  // Resolves to '' once the message has left the composer, otherwise to a reason.
  async function attemptReply(doc, wanted, text, deadline) {
    const title = clean(wanted);
    if (!title || !text.trim()) return 'empty message';
    const pause = () => new Promise(resolve => setTimeout(resolve, 50));
    let editor, typedAt = 0, why = 'the chat did not open';
    while (Date.now() < deadline) {
      const current = headerTitle(doc);
      if (editor && current !== title) return 'the chat changed';
      if (current === title) {
        const fields = doc.querySelectorAll(selectors.composer);
        if (fields.length > 1 || (editor && editor !== fields[0])) return 'message box unclear';
        why = 'message box not found';
        if (!editor && fields.length) {
          editor = fields[0];
          if (content(editor) !== '') return 'you have an unfinished draft in this chat';
          if (editor.readOnly || editor.disabled) return 'this chat is read-only';
          editor.focus();
          if (doc.activeElement !== editor || !insert(doc, editor, text)) return 'could not type the message';
          typedAt = Date.now();
          why = 'send button not found';
        } else if (editor) {
          why = 'send button not found';
          const typed = content(editor);
          if (typed !== text) {
            if (typed === '' && Date.now() - typedAt < 1000) { await pause(); continue; }
            return 'the message box changed';
          }
          const buttons = new Set([...doc.querySelectorAll(selectors.send)].map(el => el.closest(selectors.button)).filter(Boolean));
          if (buttons.size > 1) return 'send button unclear';
          const [button] = buttons;
          const ready = button && !button.disabled && button.getAttribute('aria-disabled') !== 'true';
          if (ready || (!button && Date.now() - typedAt > 1500)) {
            if (ready) button.click();
            else editor.dispatchEvent(new doc.defaultView.KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true, cancelable: true }));
            const until = Date.now() + 3000;
            while (Date.now() < until) {
              await pause();
              const now = doc.querySelector(selectors.composer);
              if (headerTitle(doc) === title && now && content(now) === '') return '';
            }
            return 'WhatsApp did not take the message';
          }
        }
      } else if (current) why = 'a different chat is open';
      await pause();
    }
    return why;
  }
  return { attemptReply, openRow, outline, selectors };
})();

if (typeof module !== 'undefined') module.exports = chat;
