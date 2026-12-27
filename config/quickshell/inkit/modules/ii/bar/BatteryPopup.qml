import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower

StyledPopup {
    id: root

    ColumnLayout {
        id: columnLayout
        anchors.centerIn: parent
        spacing: 4

        // Header
        StyledPopupHeaderRow {
            icon: "battery_android_full"
            label: Translation.tr("Battery")
        }

        StyledPopupValueRow {
            icon: "battery_charging_full"
            label: Translation.tr("Status:")
            value: Battery.stateDescription
        }

        StyledPopupValueRow {
            visible: {
                let timeValue = Battery.isCharging ? Battery.timeToFull : Battery.timeToEmpty;
                let power = Battery.energyRate;
                return (timeValue > 0 && power > 0.01);
            }
            icon: "schedule"
            label: Battery.isCharging ? Translation.tr("Time to full:") : Translation.tr("Time to empty:")
            value: {
                function formatTime(seconds) {
                    var h = Math.floor(seconds / 3600);
                    var m = Math.floor((seconds % 3600) / 60);
                    if (h > 0)
                        return `${h}h, ${m}m`;
                    else
                        return `${m}m`;
                }
                return Battery.isCharging ? formatTime(Battery.timeToFull) : formatTime(Battery.timeToEmpty);
            }
        }

        StyledPopupValueRow {
            visible: Battery.energyRate > 0.05
            icon: "bolt"
            label: Battery.isCharging ? Translation.tr("Rate:") : Translation.tr("Discharge rate:")
            value: `${Battery.energyRate.toFixed(2)}W`
        }

        StyledPopupValueRow {
            icon: "heart_check"
            label: Translation.tr("Health:")
            value: `${(Battery.health).toFixed(1)}%`
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            MaterialSymbol {
                text: "speed"
                iconSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colOnLayer0
            }

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("Power profile")
                color: Appearance.colors.colOnLayer0
            }

            Repeater {
                model: [
                    { profile: PowerProfile.PowerSaver, icon: "energy_savings_leaf", label: Translation.tr("Saver") },
                    { profile: PowerProfile.Balanced, icon: "balance", label: Translation.tr("Balanced") },
                    { profile: PowerProfile.Performance, icon: "bolt", label: Translation.tr("Performance") }
                ]

                delegate: RippleButton {
                    id: profileButton
                    required property var modelData
                    visible: modelData.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                    toggled: PowerProfiles.profile === modelData.profile
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: Appearance.rounding.full
                    onClicked: PowerProfiles.profile = modelData.profile
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: modelData.icon
                        iconSize: Appearance.font.pixelSize.normal
                        color: profileButton.toggled ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                    }
                    StyledToolTip {
                        text: modelData.label
                    }
                }
            }
        }
    }
}
