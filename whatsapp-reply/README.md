# WhatsApp Reply for Brave on Linux

1. Open `brave://extensions`, enable Developer mode, **Load unpacked**, and choose this folder.
2. Reload `https://web.whatsapp.com`, sign in and allow desktop notifications in both WhatsApp and Brave.
3. Enable an inline-reply-capable desktop daemon. Click to open, or use **Reply** to send.
4. Extension options: Look and Reduced motion (dark theme only), Desktop reply. All default on.

`./whatsapp-local` uses its own Brave profile and loads `~/Projects/whatsapp-reply` if present.
The two-renderer limit is soft; site isolation can require more processes.

Keep the original tab open. A reload, wrong chat, existing draft or nine-second timeout blocks
sending. **Not sent** keeps the reply and gives the reason. Check the composer before retrying.
The last failure's page outline (element names only, no text) is stored in the extension.
Exact titles cannot distinguish namesakes. A send click does not confirm delivery.
Page registration notifications have no onclick; opening requires a unique visible chat row.
Notifications created inside WhatsApp's own worker bypass page scripts. DOM changes may block replies.
Icons must be local or already loaded. The extension saves only settings; desktop history may retain text.

Offline checks: `node --test` and `test/e2e` (Brave, user namespaces, dbus-run-session, Python dbus/gi).
To remove, stop using the launcher or move this folder, click **Remove** in `brave://extensions`, and reload.
