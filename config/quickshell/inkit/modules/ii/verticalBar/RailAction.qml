import QtQuick
import QtQuick.Controls
import qs.services
import qs.modules.common
import qs.modules.common.widgets

AbstractButton {
    id: key
    required property string glyph
    required property string label
    property color tone: HudTokens.colText
    property bool selected: false
    width: 38
    height: 38
    padding: 0
    hoverEnabled: true
    Accessible.name: label
    RailHint { target: key; label: key.label; showing: key.hovered && key.enabled && !key.down && !key.selected }
    scale: down ? .92 : 1
    Behavior on scale { NumberAnimation { duration: Effects.duration(Motion.fast); easing.type: Easing.OutCubic } }
    background: Rectangle {
        radius: width / 2
        color: key.hovered || key.selected ? HudTokens.colSurfaceHigh : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.fast } }
    }
    contentItem: MaterialSymbol {
        text: key.glyph
        color: key.selected || key.hovered ? HudTokens.accent : key.tone
        iconSize: 21
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Behavior on color { ColorAnimation { duration: Motion.fast } }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
