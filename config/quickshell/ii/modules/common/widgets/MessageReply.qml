import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common

RowLayout {
    id: reply
    required property var entry
    readonly property var message: entry?.notification ?? null
    readonly property bool canWrite: !!message?.hasInlineReply
    readonly property bool editing: canWrite && Notifications.composingId === entry?.notificationId
    readonly property bool openChat: !canWrite && /whatsapp/i.test((entry?.appName ?? '') + ' ' + (entry?.summary ?? ''))
        && !!message?.actions?.some(a => a.identifier === 'default')
        && !message?.actions?.some(a => /reply/i.test(a.text))
    visible: !Notifications.privateView && (canWrite || openChat)
    Layout.fillWidth: true
    spacing: 8
    function finish() {
        if (entry && Notifications.composingId === entry.notificationId) {
            Notifications.composingId = -1
            if (entry.popup) entry.timer?.restart()
        }
        input.clear()
    }
    function send() {
        if (!editing || !visible || !input.text.trim()) return
        const id = entry.notificationId
        message.sendInlineReply(input.text.trim())
        finish()
        Notifications.timeoutNotification(id)
    }
    onEditingChanged: {
        if (editing) {
            Notifications.cancelTimeout(entry.notificationId)
            Qt.callLater(() => { if (reply.editing) input.forceActiveFocus() })
        } else input.clear()
    }
    onVisibleChanged: if (!visible && editing) finish()
    Component.onDestruction: if (editing) finish()
    TextField {
        id: input
        Layout.fillWidth: true; Layout.minimumWidth: 0
        visible: reply.editing
        placeholderText: reply.message?.inlineReplyPlaceholder || Translation.tr('Reply')
        color: HudTokens.colText; placeholderTextColor: HudTokens.colMuted
        background: Rectangle { radius: HudTokens.radiusSmall; color: HudTokens.surfaceStep2; border.color: input.activeFocus ? HudTokens.accent : HudTokens.edge }
        onAccepted: reply.send()
        Keys.onEscapePressed: reply.finish()
    }
    RippleButton {
        implicitHeight: 32; implicitWidth: label.implicitWidth + 24
        enabled: !reply.editing || input.text.trim().length > 0
        Accessible.name: label.text
        colBackground: HudTokens.colSurfaceHigh
        contentItem: StyledText {
            id: label
            text: reply.openChat ? Translation.tr('Open chat') : reply.editing ? Translation.tr('Send') : Translation.tr('Reply')
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            color: HudTokens.accent
        }
        onClicked: {
            if (reply.openChat) Notifications.attemptInvokeAction(reply.entry.notificationId, 'default')
            else if (reply.editing) reply.send()
            else Notifications.composingId = reply.entry.notificationId
        }
    }
    RippleButton {
        visible: reply.editing; implicitHeight: 32; implicitWidth: 32
        Accessible.name: Translation.tr('Cancel')
        contentItem: MaterialSymbol { text: 'close'; color: HudTokens.colText; iconSize: 16; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        onClicked: reply.finish()
    }
}
