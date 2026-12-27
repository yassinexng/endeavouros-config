pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets

MouseArea {
    id: card
    required property var group
    readonly property string appName: {
        const name = group.app
        if (/^brave(-browser)?(-stable)?$/i.test(name)) return 'Brave'
        const shortName = DesktopEntries.byId(name)?.name || name.split('.').pop() || 'Window'
        return shortName.charAt(0).toUpperCase() + shortName.slice(1)
    }
    required property int position
    required property bool selected
    required property bool departing
    required property int direction
    required property bool previewEnabled
    required property bool leftSide
    signal chosen()
    width: 206; height: 148
    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
    Accessible.role: Accessible.Button
    Accessible.name: `Workspace ${group.id}, ${group.app}, ${group.count} windows`
    Accessible.onPressAction: chosen()
    onClicked: chosen()
    readonly property var win: HyprlandData.windowByAddress[group.address]
    readonly property var client: previewEnabled && win?.workspace?.id === group.id && !win.hidden && !win.fullscreen && win.mapped
        ? ToplevelManager.toplevels.values.find(t => `0x${t.HyprlandToplevel?.address}` === group.address) ?? null : null
    readonly property bool captured: shot.hasContent
    readonly property string icon: Quickshell.iconPath(AppSearch.guessIcon(group.app) || 'application-x-executable')
    component Badge: Item {
        required property int extent
        width: extent; height: extent; anchors.centerIn: parent
        IconImage { id: logo; anchors.fill: parent; source: card.icon }
        Text {
            anchors.centerIn: parent; visible: logo.status !== Image.Ready
            text: card.group.app.slice(0,1).toUpperCase(); color: HudTokens.accent
            font.pixelSize: parent.height*.7; font.weight: Font.DemiBold
        }
    }
    property real hover: containsMouse ? 1 : 0
    required property real entry
    opacity: entry
    required property var dock
    transform: Translate { x: -22*card.dock.dx*(1-card.entry); y: -22*card.dock.dy*(1-card.entry) }
    Behavior on hover { NumberAnimation { duration: 72; easing.type: Easing.OutCubic } }
    Item {
        id: stack
        width: 166; height: 106
        x: card.leftSide ? 14+6*card.hover : 24-8*card.hover; y: 15
        scale: card.pressed ? .95 : card.selected ? 1 : .93 + .07*card.hover
        Behavior on scale { NumberAnimation { duration: 60; easing.type: Easing.OutQuad } }
        transform: Rotation {
            origin.x: stack.width/2; origin.y: stack.height/2
            axis.y: 1; axis.z: 0; angle: card.selected ? 0 : (card.leftSide ? 18 : -14)*(1-card.hover)
            Behavior on angle { NumberAnimation { duration: 70; easing.type: Easing.OutCubic } }
        }
        Repeater {
            model: Math.max(0,Math.min(2,card.group.count-1))
            delegate: Rectangle {
                required property int index
                width: stack.width; height: stack.height; radius: 12
                x: (index+1)*5; y: -(index+1)*5; z: -index-1
                color: HudTokens.surfaceStep3; border.color: Qt.alpha(HudTokens.colText,.26)
            }
        }
        ClippingRectangle {
            anchors.fill: parent; radius: 12; color: HudTokens.surfaceStep2
            Badge { extent: 42; visible: !card.captured }
            ScreencopyView {
                id: shot
                anchors.fill: parent
                paintCursor: false
                captureSource: card.client
                constraintSize: InkFx.battery ? Qt.size(204,132) : Qt.size(284,182)
                live: false
                onCaptureSourceChanged: live = !!captureSource
                Component.onCompleted: if (captureSource && !hasContent) live = true
                onHasContentChanged: if (hasContent) live = false
                Timer { interval: 450; running: shot.live; onTriggered: shot.live = false }
            }
        }
        Rectangle {
            anchors.fill: parent; radius: 12; color: 'transparent'
            border.width: card.selected ? 2 : 1; border.color: card.selected || card.containsMouse ? HudTokens.accent : Qt.alpha(HudTokens.colTextHigh,.33)
        }
    }
    Rectangle {
        x: 12; y: 99; width: 36; height: 36; radius: 11
        color: HudTokens.colBackground; border.color: Qt.alpha(HudTokens.colText,.22)
        Badge { extent: 26 }
    }
    Rectangle {
        x: 52; y: 112; height: 23; radius: 11.5; width: Math.min(148,label.implicitWidth+16)
        color: HudTokens.colBackground
        Text {
            id: label; anchors.centerIn: parent
            font.family: 'Inter'; font.pixelSize: 11; font.weight: Font.DemiBold
            color: card.containsMouse ? HudTokens.accent : HudTokens.colTextHigh
            width: parent.width-16; elide: Text.ElideRight; textFormat: Text.PlainText
            text: card.appName + (card.group.count>1 ? `  ·  ${card.group.count}` : '')
        }
    }
}
