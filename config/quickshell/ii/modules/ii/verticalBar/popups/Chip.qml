import QtQuick
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.widgets

AbstractButton {
    id: chip
    property bool selected: false
    property color tint: HudTokens.accent
    implicitHeight: 32
    implicitWidth: implicitContentWidth + 20
    Accessible.name: text
    opacity: enabled ? 1 : 0.5
    background: Rectangle {
        radius: HudTokens.radiusSmall
        color: chip.down || chip.selected ? chip.tint : chip.hovered ? HudTokens.colSurfaceHigh : HudTokens.surfaceStep2
        border.color: chip.visualFocus ? HudTokens.colWhite : HudTokens.edge
    }
    contentItem: StyledText {
        text: chip.text
        font.pixelSize: Typo.label.pixelSize
        elide: Text.ElideRight
        color: chip.down || chip.selected ? HudTokens.colBackground : HudTokens.colText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
