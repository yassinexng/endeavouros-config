import QtQuick
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.widgets

AbstractButton {
    id: button
    property string buttonIcon
    property string buttonText
    implicitWidth: 116
    implicitHeight: 84
    hoverEnabled: true
    Accessible.name: buttonText
    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) button.click() }
    Keys.onEnterPressed: event => { if (!event.isAutoRepeat) button.click() }
    background: Rectangle {
        radius: HudTokens.radiusMedium
        color: button.pressed ? HudTokens.colSurfaceHigh : button.hovered || button.activeFocus ? HudTokens.surfaceStep3 : HudTokens.surfaceStep2
        border.color: button.activeFocus ? HudTokens.accent : HudTokens.edge
        Behavior on color { ColorAnimation { duration: Motion.fast } }
    }
    contentItem: Item {
        MaterialSymbol {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 12; text: button.buttonIcon; iconSize: 24
            color: button.activeFocus || button.hovered ? HudTokens.accent : HudTokens.colNeutral
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 42; width: parent.width - 8; text: button.buttonText
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
            maximumLineCount: 2; elide: Text.ElideRight
            font.pixelSize: Typo.label.pixelSize; color: HudTokens.colText
        }
    }
}
