import qs
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Rectangle {
    implicitWidth: label.implicitWidth + 24
    implicitHeight: 32
    radius: HudTokens.radiusLarge
    color: HudTokens.cardInk
    border.color: HudTokens.edge
    StyledText {
        id: label
        anchors.centerIn: parent
        text: GlobalStates.capsLock ? '⇪  Caps on' : '⇪  Caps off'
        font.pixelSize: Typo.label.pixelSize
        color: GlobalStates.capsLock ? HudTokens.accent : HudTokens.colMuted
    }
}
