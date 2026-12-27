import QtQuick
import QtQuick.Controls
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

MouseArea {
    id: control
    required property string label
    required property string glyph
    required property bool selected
    property color ink: HudTokens.colNeutral
    signal activate()
    property var secondaryAction: () => GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen
    width: 44
    height: 38
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    Accessible.name: label
    Accessible.role: Accessible.Button
    Accessible.onPressAction: activate()
    RailHint { target: control; label: control.label; showing: control.containsMouse && !control.selected && !control.pressed }
    onClicked: event => {
        if (event.button === Qt.RightButton) control.secondaryAction()
        else if (event.button === Qt.MiddleButton) GlobalStates.volumePopupOpen = !GlobalStates.volumePopupOpen
        else activate()
    }
    onWheel: event => {
        if (event.angleDelta.y > 0) Audio.incrementVolume()
        else if (event.angleDelta.y < 0) Audio.decrementVolume()
    }
    Rectangle {
        anchors.centerIn: parent
        width: 42; height: 36; radius: 12
        border.width: 1; border.color: HudTokens.edge
        color: control.selected || control.pressed ? HudTokens.colSurfaceHigh : HudTokens.surfaceStep2
        opacity: control.selected || control.containsMouse || control.pressed ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Effects.duration(Motion.fast) } }
        Behavior on color { ColorAnimation { duration: Effects.duration(Motion.fast) } }
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 3; radius: 1.5; color: HudTokens.accent
        height: control.selected ? 14 : 0
        Behavior on height { NumberAnimation { duration: Motion.fast; easing.type: Easing.OutCubic } }
    }
    MaterialSymbol {
        anchors.centerIn: parent
        text: control.glyph
        iconSize: 21
        color: control.selected || control.containsMouse ? HudTokens.accent : control.ink
        scale: control.pressed ? .94 : 1
        Behavior on scale { NumberAnimation { duration: Motion.fast; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Motion.fast } }
    }
}
