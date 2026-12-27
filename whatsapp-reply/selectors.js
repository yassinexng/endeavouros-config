// Isolated world only. Never look for a send control outside the open chat.
const chat = (() => {
  const selectors = {
    header: '#main > header',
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
    send: '#main footer button[aria-label="Send"], #main footer [data-icon="send"], #main footer [data-testid="send"]',
    button: 'button, [role="button"]',
    chatRows: '#pane-side :is([role="row"], [role="listitem"]) span[dir="auto"][title]'
  };

  function titleOf(el) {
    if (el.checkVisibility?.({ visibilityProperty: true, opacityProperty: true }) === false) return null;
    const title = el.getAttribute('title') ?? el.textContent;
    return el.textContent === title ? title : null;
  }

  // Registration.showNotification has no onclick. Only open a unique exact row.
  function openRow(doc, title) {
    const rows = [...doc.querySelectorAll(selectors.chatRows)].filter(el => titleOf(el) === title);
    if (rows.length !== 1) return false;
    rows[0].click();
    return true;
  }

  function headerTitle(doc) {
    const headers = doc.querySelectorAll(selectors.header);
    if (headers.length !== 1) return headers.length ? null : undefined;
    const titles = headers[0].querySelectorAll(selectors.title);
    if (titles.length !== 1) return titles.length ? null : undefined;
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

  async function attemptReply(doc, title, text, deadline) {
    if (!title.trim() || !text.trim()) return false;
    let editor;
    while (Date.now() < deadline) {
      const current = headerTitle(doc);
      if (current === null || (editor && current !== title)) return false;
      if (current === title) {
        const fields = doc.querySelectorAll(selectors.composer);
        if (fields.length > 1 || (editor && editor !== fields[0])) return false;
        if (!editor && fields.length) {
          editor = fields[0];
          if (content(editor) !== '' || editor.readOnly || editor.disabled) return false;
          editor.focus();
          if (doc.activeElement !== editor || headerTitle(doc) !== title || content(editor) !== '' ||
              Date.now() >= deadline || !insert(doc, editor, text)) return false;
          // Allow input handlers and the editor's render to finish before verifying.
        } else if (editor) {
          if (content(editor) !== text || doc.activeElement !== editor) return false;
          const buttons = new Set([...doc.querySelectorAll(selectors.send)].map(el => el.closest(selectors.button)));
          if (buttons.size > 1) return false;
          const [button] = buttons;
          if (button && !button.disabled && button.getAttribute('aria-disabled') !== 'true') {
            if (Date.now() >= deadline) return false;
            button.click();
            return true;
          }
        }
      }
      await new Promise(resolve => setTimeout(resolve, 50));
    }
    return false;
  }
  return { attemptReply, openRow, selectors };
})();

if (typeof module !== 'undefined') module.exports = chat;
