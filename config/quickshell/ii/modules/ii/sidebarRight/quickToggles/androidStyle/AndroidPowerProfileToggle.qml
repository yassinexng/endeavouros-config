import qs
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.models.quickToggles
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower

AndroidQuickToggleButton {
    id: root
    toggleModel: PowerProfilesToggle {}

    // 3-segment switcher when expanded: Active cyan plate @ 18%, inactive HudTokens.surfaceStep2, 140ms cross-fade
    Rectangle {
        anchors.fill: parent
        visible: root.expandedSize
        radius: HudTokens.radiusMedium
        color: "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 4

            Repeater {
                model: [
                    { profile: PowerProfile.PowerSaver, icon: "energy_savings_leaf", name: "Saver" },
                    { profile: PowerProfile.Balanced, icon: "airwave", name: "Balanced" },
                    { profile: PowerProfile.Performance, icon: "local_fire_department", name: "Perf" }
                ]

                Rectangle {
                    id: segBtn
                    required property var modelData
                    readonly property bool isActive: PowerProfiles.profile === modelData.profile
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: HudTokens.radiusSmall
                    color: isActive
                        ? ColorUtils.transparentize(Appearance.colors.colPrimary, 1 - Appearance.alpha18)
                        : "transparent"
                    border.width: isActive ? 1 : 0
                    border.color: ColorUtils.transparentize(Appearance.colors.colPrimary, 1 - Appearance.alpha40)

                    Behavior on color { ColorAnimation { duration: Effects.duration(140) } }
                    Behavior on border.color { ColorAnimation { duration: Effects.duration(140) } }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true
                        onClicked: {
                            PowerProfiles.profile = segBtn.modelData.profile;
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 2

                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                text: segBtn.modelData.icon
                                iconSize: 18
                                color: Appearance.colors.colOnLayer1
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: segBtn.modelData.name
                                font.pixelSize: Typo.caption.pixelSize
                                font.weight: segBtn.isActive ? Font.Medium : Font.Normal
                                color: segBtn.isActive ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                            }
                        }
                    }
                }
            }
        }
    }
}
