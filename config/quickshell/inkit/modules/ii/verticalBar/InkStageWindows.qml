pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.services
import qs.modules.common

PanelWindow {
    id: panel
    required property var group
    required property var dock
    required property int inset
    required property int center
    readonly property bool pointerInside: hover.hovered
    signal chosen(string address)
    WlrLayershell.namespace: 'ink-stage-windows'
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusiveZone: 0
    anchors { top: true; left: true }
    implicitWidth: Math.min(340, dock.width - (dock.horizontal ? 0 : inset) - 2*dock.gap)
    implicitHeight: Math.min(dock.height - (dock.horizontal ? inset : 0) - 2*dock.gap, 22 + Math.min(group.windows.length,6)*86)
    margins.left: dock.horizontal ? Math.max(dock.gap, Math.min(dock.width-implicitWidth-dock.gap,center-implicitWidth/2))
                                  : dock.dx > 0 ? inset : dock.width-implicitWidth-inset
    margins.top: !dock.horizontal ? Math.max(dock.gap, Math.min(dock.height-implicitHeight-dock.gap,center-implicitHeight/2))
                                 : dock.dy > 0 ? inset : dock.height-implicitHeight-inset
    color: 'transparent'
    HoverHandler { id: hover; blocking: false }
    Rectangle {
        anchors.fill: parent; anchors.margins: 4
        color: HudTokens.colBackground; radius: 18
        border.color: Qt.alpha(HudTokens.colText,.2)
        ListView {
            id: list
            anchors.fill: parent; anchors.margins: 7
            clip: true; cacheBuffer: 0
            boundsBehavior: Flickable.StopAtBounds
            model: panel.group.windows
            delegate: MouseArea {
                id: tile
                required property var modelData
                width: list.width; height: 86
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                readonly property var win: HyprlandData.windowByAddress[modelData.address]
                readonly property var client: ToplevelManager.toplevels.values.find(t => `0x${t.HyprlandToplevel?.address}` === modelData.address) ?? null
                readonly property bool inView: y+height>list.contentY && y<list.contentY+list.height
                readonly property bool canShow: inView && win?.workspace?.id === panel.group.id && win.mapped && !win.hidden && !win.fullscreen
                onClicked: panel.chosen(modelData.address)
                Rectangle {
                    anchors.fill: parent; anchors.margins: 2; radius: 12
                    color: tile.containsMouse ? HudTokens.surfaceStep3 : HudTokens.surfaceStep2
                    border.color: tile.containsMouse ? HudTokens.accent : 'transparent'
                    ClippingRectangle {
                        x: 8; anchors.verticalCenter: parent.verticalCenter; width: 105; height: 66; radius: 8
                        color: HudTokens.colBackground
                        IconImage {
                            anchors.centerIn: parent; implicitSize: 28; visible: !picture.hasContent
                            source: Quickshell.iconPath(AppSearch.guessIcon(tile.modelData.app) || 'application-x-executable')
                        }
                        ScreencopyView {
                            id: picture
                            anchors.fill: parent; paintCursor: false
                            captureSource: tile.canShow && (!InkFx.battery || tile.containsMouse || tile.y < 3*tile.height) ? tile.client : null
                            constraintSize: Qt.size(210,132)
                            live: false
                            onCaptureSourceChanged: live = !!captureSource
                            Component.onCompleted: if (captureSource && !hasContent) live = true
                            onHasContentChanged: if (hasContent) live = false
                            Timer { interval: 280; running: picture.live; onTriggered: picture.live = false }
                        }
                    }
                    Column {
                        x: 124; width: parent.width-136; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                        Text {
                            width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                            text: tile.modelData.app; font.pixelSize: 12; font.weight: Font.DemiBold; color: HudTokens.accent
                        }
                        Text {
                            width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                            text: tile.client?.title || tile.win?.title || 'Window'
                            color: HudTokens.colTextHigh; font.pixelSize: 13; wrapMode: Text.Wrap; maximumLineCount: 2
                        }
                    }
                }
            }
        }
    }
}
