import QtQuick
import QtQuick.Layouts
import qs.modules.common

Rectangle {
    id: section
    required property string heading
    required property string glyph
    default property alias items: contents.data
    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: 400
    implicitHeight: contents.implicitHeight + 48
    color: HudTokens.surfaceStep2
    radius: HudTokens.radiusLarge
    ColumnLayout {
        id: contents
        x: 24; y: 24; width: parent.width - 48; spacing: 12
        RowLayout {
            spacing: 12
            MaterialSymbol { text: section.glyph; iconSize: 22; color: HudTokens.accent }
            StyledText { text: section.heading; font.pixelSize: 18; font.weight: Font.DemiBold; color: HudTokens.colTextHigh }
        }
    }
}
