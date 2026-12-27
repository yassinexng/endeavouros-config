import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common

AbstractButton {
    id: control
    required property string label
    required property string keyPath
    required property bool stateValue
    Layout.fillWidth: true
    implicitHeight: 32
    Accessible.name: label
    Accessible.role: Accessible.CheckBox
    Accessible.checked: stateValue
    onClicked: Config.setNestedValue(keyPath, !stateValue)
    contentItem: RowLayout {
        StyledText { Layout.fillWidth: true; text: control.label; color: HudTokens.colText }
        Rectangle {
            implicitWidth: 40; implicitHeight: 22; radius: height / 2
            color: control.stateValue ? HudTokens.accent : HudTokens.colSurfaceHigh
            border.color: control.visualFocus ? HudTokens.colWhite : HudTokens.edge
            Rectangle {
                width: 14; height: 14; radius: 7; y: 4; x: control.stateValue ? 22 : 4
                color: control.stateValue ? HudTokens.colBackground : HudTokens.colText
                Behavior on x { NumberAnimation { duration: Motion.fast } }
            }
        }
    }
}
