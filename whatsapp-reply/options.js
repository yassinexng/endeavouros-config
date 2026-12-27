'use strict';
chrome.storage.local.get({ look: true, reducedMotion: true, desktopReply: true }).then(prefs => {
  for (const input of document.querySelectorAll('input')) {
    input.checked = prefs[input.id];
    input.disabled = false;
    input.onchange = async () => {
      try {
        await chrome.storage.local.set({ [input.id]: input.checked });
      } catch {
        input.checked = !input.checked;
        document.querySelector('[role=status]').textContent = 'Could not save. Reload and try again.';
      }
    };
  }
});
