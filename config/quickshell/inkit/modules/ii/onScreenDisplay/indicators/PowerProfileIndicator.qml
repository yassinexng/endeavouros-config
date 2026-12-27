import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower

// Power profile OSD. Mirrors the segmented switcher in the control center
// so the same three states read identically everywhere.
Item {
    id: root

    readonly property var profiles: [
        { profile: PowerProfile.PowerSaver, icon: "energy_savings_leaf", label: Translation.tr("Saver") },
        { profile: PowerProfile.Balanced, icon: "airwave", label: Translation.tr("Balanced") },
        { profile: PowerProfile.Performance, icon: "local_fire_department", label: Translation.tr("Performance") }
    ]

    readonly property int cardWidth: 288
    readonly property int cardHeight: 64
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
                margins: 8
            }
            spacing: 6

            Repeater {
                model: root.profiles

                Rectangle {
                    id: segment
                    required property var modelData
                    readonly property bool active: PowerProfiles.profile === modelData.profile

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: HudTokens.radiusSmall
                    color: segment.active
                        ? ColorUtils.transparentize(Appearance.colors.colPrimary, 1 - Appearance.alpha18)
                        : "transparent"
                    border.width: segment.active ? 1 : 0
                    border.color: ColorUtils.transparentize(Appearance.colors.colPrimary, 1 - Appearance.alpha40)

                    Behavior on color {
                        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                    }
                    Behavior on border.color {
                        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignHCenter
                            text: segment.modelData.icon
                            iconSize: 18
                            color: Appearance.colors.colOnLayer1
                            renderType: Text.QtRendering
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: segment.modelData.label
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            font.weight: segment.active ? Font.Medium : Font.Normal
                            color: segment.active ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                        }
                    }
                }
            }
        }
    }
}
