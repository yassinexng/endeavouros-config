import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Unified HUD status OSD: same card, icon plate and spacing as the value OSD.
Item {
    id: root
    required property string icon
    required property string name
    required property string valueText
    property bool rotateIcon: false

    readonly property int cardWidth: 232
    readonly property int cardHeight: 56
    readonly property real elevationMargin: Appearance.sizes.elevationMargin

    implicitWidth: cardWidth + 2 * elevationMargin
    implicitHeight: cardHeight + 2 * elevationMargin

    StyledRectangularShadow {
        target: card
    }

    Rectangle {
        id: card
        anchors {
            fill: parent
            margins: root.elevationMargin
        }
        radius: Appearance.rounding.normal
        color: Appearance.m3colors.m3surfaceContainerHigh
        border.width: 1
        border.color: ColorUtils.transparentize(Appearance.m3colors.m3outlineVariant, 0.55)

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 12
                rightMargin: 16
                topMargin: 12
                bottomMargin: 12
            }
            spacing: 12

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 30
                implicitHeight: 30
                radius: HudTokens.radiusMedium
                color: ColorUtils.transparentize(Appearance.colors.colPrimary, 1 - Appearance.alpha12)

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.icon
                    iconSize: 19
                    rotation: root.rotateIcon ? 180 : 0
                    color: Appearance.colors.colOnLayer1
                    renderType: Text.QtRendering
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    text: root.name
                    color: Appearance.colors.colSubtext
                    font.pixelSize: Appearance.font.pixelSize.smaller
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.valueText
                    color: Appearance.colors.colOnLayer0
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }
        }
    }
}
