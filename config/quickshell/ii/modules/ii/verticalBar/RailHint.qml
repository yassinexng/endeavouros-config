pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.common

LazyLoader {
    id: hint
    required property Item target
    required property string label
    required property bool showing
    onShowingChanged: {
        if (showing) delay.restart()
        else { delay.stop(); active = false }
    }
    property Timer delay: Timer {
        interval: 170
        onTriggered: hint.active = hint.showing && hint.target.visible
    }
    component: PanelWindow {
        id: surface
        screen: hint.target.QsWindow.window?.screen ?? Quickshell.screens[0]
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:railHint"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}
        anchors { top: true; left: true }
        margins.left: HudTokens.dockWidth + 7
        margins.top: {
            const center = hint.target.mapToItem(null, 0, hint.target.height / 2).y
            return Math.max(0, Math.round(HudTokens.gapsOut + center - implicitHeight / 2))
        }
        implicitWidth: Math.min(326, Math.ceil(caption.implicitWidth) + 26)
        implicitHeight: 32
        Rectangle {
            anchors.fill: parent
            radius: 12
            color: HudTokens.colBackground
            border.width: 1
            border.color: HudTokens.colSurfaceHigh
            Text {
                id: caption
                anchors.centerIn: parent
                width: Math.min(300, implicitWidth)
                text: hint.label.replace(/[\r\n]+/g, " ")
                textFormat: Text.PlainText
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
                font.family: "Inter"
                font.pixelSize: 13
                font.weight: Font.Medium
                color: HudTokens.colTextHigh
            }
        }
    }
}
