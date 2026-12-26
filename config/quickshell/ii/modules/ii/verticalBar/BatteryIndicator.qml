// Battery capsule widget for vertical dock
import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.modules.ii.bar as Bar
import qs.modules.common.functions

MouseArea {
    id: root
    property bool borderless: Config.options.bar.borderless
    readonly property var chargeState: Battery.chargeState
    readonly property string chargingStateString: Battery.chargingStateString
    readonly property bool isCharging: Battery.isCharging
    readonly property bool isPluggedIn: Battery.isPluggedIn
    readonly property bool isPluggedNotCharging: Battery.isPluggedNotCharging
    readonly property real percentage: Battery.percentage
    readonly property bool isLow: percentage <= 0.20

    implicitWidth: 44
    implicitHeight: 52
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton



    onClicked: event => {
        if (event.button === Qt.RightButton) {
            if (PowerProfiles.profile === PowerProfile.PowerSaver) {
                PowerProfiles.profile = PowerProfile.Balanced;
            } else if (PowerProfiles.profile === PowerProfile.Balanced) {
                PowerProfiles.profile = PowerProfile.Performance;
            } else {
                PowerProfiles.profile = PowerProfile.PowerSaver;
            }
        } else {
            GlobalStates.batteryPopupOpen = !GlobalStates.batteryPopupOpen;
        }
    }

    Timer {
        id: lowBatteryPulseTimer
        interval: 60000
        repeat: true
        running: root.isLow && !root.isCharging && !root.isPluggedIn
        onTriggered: {
            if (!Effects.animationsDisabled) {
                lowPulseAnim.restart();
            }
        }
    }

    SequentialAnimation {
        id: lowPulseAnim
        NumberAnimation {
            target: capsule
            property: "scale"
            from: 1.0
            to: 1.06
            duration: 80
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: capsule
            property: "scale"
            from: 1.06
            to: 1.0
            duration: 80
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        id: capsule
        anchors.centerIn: parent
        width: 38
        Layout.alignment: Qt.AlignHCenter
        height: 48
        radius: HudTokens.radiusMedium

        scale: (!Effects.animationsDisabled && root.pressed) ? 0.93 : ((!Effects.animationsDisabled && root.containsMouse) ? 1.04 : 1.0)
        Behavior on scale {
            enabled: !lowPulseAnim.running
            NumberAnimation {
                duration: (!Effects.animationsDisabled && root.pressed) ? 50 : 80
                easing.type: Easing.OutCubic
            }
        }

        color: GlobalStates.batteryPopupOpen
            ? ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
            : (root.isLow
                ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18)
                : (root.isCharging
                    ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18)
                    : (root.isPluggedNotCharging
                        ? ColorUtils.applyAlpha(HudTokens.colBlue, HudTokens.alpha18)
                        : ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha88))))

        border.width: 1
        border.color: GlobalStates.batteryPopupOpen
            ? HudTokens.colCyan
            : (root.isLow
                ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha40)
                : (root.isCharging
                    ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40)
                    : (root.isPluggedNotCharging ? ColorUtils.applyAlpha(HudTokens.colBlue, HudTokens.alpha40) : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25))))

        Behavior on color { ColorAnimation { duration: Effects.duration(200) } }
        Behavior on border.color { ColorAnimation { duration: Effects.duration(200) } }

        Rectangle {
            anchors.centerIn: parent
            width: parent.width + 4
            height: parent.height + 4
            radius: HudTokens.radiusLarge
            color: "transparent"
            border.width: 1
            border.color: GlobalStates.batteryPopupOpen ? HudTokens.colCyan : (root.isLow ? HudTokens.colPink : (root.isCharging ? HudTokens.colCyan : (root.isPluggedNotCharging ? HudTokens.colBlue : HudTokens.colViolet)))
            opacity: ((root.containsMouse || GlobalStates.batteryPopupOpen || root.isCharging || root.isLow || root.isPluggedNotCharging) && Effects.glow) ? 0.35 : 0
            visible: Effects.glow
            Behavior on opacity { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            visible: Effects.bevel
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: HudTokens.radiusMedium
            color: Depth.bevelTop
        }
        Rectangle {
            visible: Effects.bevel
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: HudTokens.radiusMedium
            color: Depth.bevelBottom
        }


        // Battery level gauge and charging status
        Row {
            anchors.centerIn: parent
            spacing: 4

            Rectangle {
                id: gaugeTrack
                width: 4
                height: 32
                radius: HudTokens.radiusHairline
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha88)
                clip: true

                Rectangle {
                    visible: Effects.bevel
                    anchors { top: parent.top; left: parent.left; right: parent.right }
                    height: 1
                    color: Depth.bevelTop
                }

                Rectangle {
                    id: fillBar
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    height: Math.max(2, Math.round(32 * Math.min(1.0, Math.max(0.02, root.percentage))))
                    radius: HudTokens.radiusHairline
                    color: {
                        if (root.isCharging) return HudTokens.colCyan;
                        if (root.isPluggedNotCharging) return HudTokens.colBlue;
                        if (root.isLow) return HudTokens.colPink;
                        return HudTokens.colNeutral;
                    }

                    Behavior on height { NumberAnimation { duration: Effects.duration(300); easing.type: Easing.OutQuart } }
                    Behavior on color { ColorAnimation { duration: Effects.duration(200) } }

                    Rectangle {
                        visible: root.isCharging
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        height: 1
                        color: HudTokens.colCyan
                    }
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                MaterialSymbol {
                    id: boltIcon
                    anchors.right: parent.right
                    iconSize: 13
                    text: {
                        if (root.isCharging) return "bolt";
                        if (root.isPluggedNotCharging) return "power";
                        if (root.isLow) return "battery_alert";
                        return "battery_android_full";
                    }
                    color: HudTokens.colText
                    fill: (root.isCharging || root.isLow || root.isPluggedNotCharging) ? 1 : 0

                    Connections {
                        target: root
                        function onIsChargingChanged() {
                            if (root.isCharging && !Effects.animationsDisabled) {
                                boltPulseAnim.restart();
                            }
                        }
                    }

                    NumberAnimation {
                        id: boltPulseAnim
                        target: boltIcon
                        property: "scale"
                        from: 1.3
                        to: 1.0
                        duration: 80
                        easing.type: Easing.OutCubic
                    }
                }

                StyledText {
                    anchors.right: parent.right
                    font.family: Typo.value.fontFamily
                    font.pixelSize: Typo.value.pixelSize
                    font.features: Typo.value.features
                    horizontalAlignment: Text.AlignRight
                    color: HudTokens.colText
                    text: `${Math.round(root.percentage * 100)}%`
                }
            }
        }

        Rectangle {
            id: focusRing
            anchors.centerIn: parent
            width: parent.width + 2
            height: parent.height + 2
            radius: HudTokens.radiusMedium
            color: "transparent"
            border.width: 1
            border.color: root.isLow ? HudTokens.colPink : (root.isCharging ? HudTokens.colCyan : (root.isPluggedNotCharging ? HudTokens.colBlue : HudTokens.colViolet))
            visible: !Effects.animationsDisabled && Effects.glow
            scale: (root.containsMouse && !Effects.animationsDisabled) ? 1.0 : 0.92
            opacity: (root.containsMouse && !Effects.animationsDisabled && Effects.glow) ? 0.40 : 0.0
            Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
        }

        transform: [
            Scale {
                origin.x: 19
                origin.y: 24
                xScale: (root.containsMouse && !Effects.animationsDisabled) ? 1.06 : 1.0
                yScale: (root.containsMouse && !Effects.animationsDisabled) ? 1.06 : 1.0
                Behavior on xScale { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
                Behavior on yScale { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
            },
            Translate {
                y: (root.containsMouse && !Effects.animationsDisabled) ? -1 : 0
                Behavior on y { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
            }
        ]


    }


    // Battery tooltip and interactive popup trigger
    Bar.BatteryPopup {
        id: batteryPopup
        hoverTarget: root
        active: !GlobalStates.batteryPopupOpen && root.containsMouse
    }
}
