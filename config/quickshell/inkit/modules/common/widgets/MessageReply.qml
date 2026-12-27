import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common

RowLayout {
    id: reply
    required property var entry
    required property bool cardHovered
    readonly property var replyWindow: QsWindow.window
    readonly property var message: entry?.notification ?? null
    readonly property bool canWrite: !!message?.tracked && !!message.hasInlineReply
    readonly property bool editing: Notifications.composer === reply
    readonly property bool sent: !!entry?.sent?.running
    readonly property bool openChat: !canWrite && /whatsapp/i.test((entry?.appName ?? '') + ' ' + (entry?.summary ?? ''))
        && !!message?.actions?.some(a => a.identifier === 'default')
        && !message?.actions?.some(a => /reply/i.test(a.text))
    visible: !Notifications.privateView && (canWrite || openChat || editing || sent || !!entry?.draft)
    Layout.fillWidth: true
    spacing: 8
    function begin() {
        if (!visible || sent || !entry || (!canWrite && !entry.draft)) return
        Notifications.composer?.finish(false)
        entry.replyApp = entry.appName
        Notifications.cancelTimeout(entry.notificationId)
        input.text = entry.draft
        Notifications.composer = reply
        Qt.callLater(() => { if (reply.editing) input.forceActiveFocus() })
    }
    function finish(clear = true) {
        if (!editing) return
        input.focus = false
        Notifications.composer = null
        if (!entry) return
        if (clear) entry.draft = ''
        if (sent) return
        if (!message && !entry.draft) Notifications.discardNotification(entry.notificationId)
        else if (entry.popup) entry.timer?.restart()
    }
    function send() {
        if (!editing || !visible || !input.text.trim() || !canWrite) return
        if (!Notifications.list.includes(entry)) return
        try { message.sendInlineReply(input.text.trim()) }
        catch (error) { console.warn('[Reply] Could not send:', error); return }
        entry.sent.restart()
        finish()
    }
    onVisibleChanged: if (!visible) finish(false)
    Component.onDestruction: {
        finish(false)
    }
    TextField {
        id: input
        Layout.fillWidth: true; Layout.minimumWidth: 0
        visible: reply.editing
        selectByMouse: true
        onTextEdited: if (reply.entry) reply.entry.draft = text
        placeholderText: reply.message?.inlineReplyPlaceholder || Translation.tr('Reply')
        color: HudTokens.colText; placeholderTextColor: HudTokens.colMuted
        background: Rectangle { radius: HudTokens.radiusSmall; color: HudTokens.surfaceStep2; border.color: input.activeFocus ? HudTokens.accent : HudTokens.edge }
        onAccepted: reply.send()
        Keys.onEscapePressed: reply.finish()
    }
    RippleButton {
        implicitHeight: 32; implicitWidth: label.implicitWidth + 24
        enabled: !reply.sent && (!reply.editing || (reply.canWrite && input.text.trim().length > 0))
        Accessible.name: label.text
        colBackground: HudTokens.colSurfaceHigh
        contentItem: StyledText {
            id: label
            text: reply.sent ? Translation.tr('Sending…')
                : reply.editing ? (reply.canWrite ? Translation.tr('Send') : Translation.tr('Unavailable'))
                : reply.entry?.draft ? Translation.tr('Draft')
                : reply.openChat ? Translation.tr('Open chat') : Translation.tr('Reply')
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            color: HudTokens.accent
        }
        onClicked: {
            if (reply.editing) reply.send()
            else if (reply.openChat && !reply.entry?.draft) Notifications.attemptInvokeAction(reply.entry.notificationId, 'default')
            else reply.begin()
        }
    }
    RippleButton {
        visible: reply.editing; implicitHeight: 32; implicitWidth: 32
        Accessible.name: Translation.tr('Cancel')
        contentItem: MaterialSymbol { text: 'close'; color: HudTokens.colText; iconSize: 16; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        onClicked: reply.finish()
    }
}
