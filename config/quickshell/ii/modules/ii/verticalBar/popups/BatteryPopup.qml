// Battery status and power profile popup
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

PanelWindow {
    id: root
    visible: GlobalStates.batteryPopupOpen

    property real displayedWattage: Battery.energyRate
    Behavior on displayedWattage {
        NumberAnimation { duration: Effects.duration(200); easing.type: Easing.OutQuad }
    }

    function hide() {
        GlobalStates.batteryPopupOpen = false;
    }

    exclusiveZone: 0
    implicitWidth: 346
    implicitHeight: mainContainer.implicitHeight
    WlrLayershell.namespace: "quickshell:batteryPopup"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    anchors {
        left: true
        bottom: true
    }
    margins {
        left: 4
        bottom: 16
    }

    onVisibleChanged: {
        if (visible) {
            GlobalFocusGrab.addDismissable(root);
        } else {
            GlobalFocusGrab.removeDismissable(root);
        }
    }

    Connections {
        target: GlobalFocusGrab
        function onDismissed() {
            root.hide();
        }
    }

    Item {
        anchors.fill: parent
        focus: root.visible
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.hide();
            }
        }
    }

    IpcHandler {
        target: "batteryPopup"
        function toggle(): void {
            GlobalStates.batteryPopupOpen = !GlobalStates.batteryPopupOpen;
        }
        function open(): void {
            GlobalStates.batteryPopupOpen = true;
        }
        function close(): void {
            GlobalStates.batteryPopupOpen = false;
        }
    }

    Item {
        id: popupContent
        width: 340
        implicitHeight: mainContainer.implicitHeight
        height: implicitHeight
        anchors.right: parent.right
        anchors.top: parent.top

        scale: root.visible ? 1.0 : 0.97
        opacity: root.visible ? 1.0 : 0.0
        transformOrigin: Item.BottomLeft
        Behavior on scale { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        Behavior on opacity { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }

        transform: Translate {
            x: root.visible ? 0 : -4
            Behavior on x { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        }

        Rectangle {
            id: mainContainer
            width: parent.width
            implicitHeight: contentCol.implicitHeight + 24
            height: implicitHeight
            radius: HudTokens.radiusLarge
            color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
            border.width: 1
            border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)
            gradient: Gradient {
                GradientStop { position: 0.0; color: ColorUtils.applyAlpha(HudTokens.surfaceStep1, HudTokens.alpha88) }
                GradientStop { position: 1.0; color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88) }
            }

            Rectangle {
                visible: Effects.bevel
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                radius: HudTokens.radiusLarge
                color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
            }
            Rectangle {
                visible: Effects.bevel
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                radius: HudTokens.radiusLarge
                color: ColorUtils.applyAlpha(HudTokens.colBlack, HudTokens.alpha40)
            }

        ColumnLayout {
            id: contentCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 12
            }
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                MaterialSymbol {
                    text: Battery.isCharging ? "bolt" : (Battery.isPluggedNotCharging ? "power" : "battery_android_full")
                    iconSize: 20
                    color: Battery.isCharging ? HudTokens.colCyan : (Battery.isPluggedNotCharging ? HudTokens.colBlue : (Battery.isLow ? HudTokens.colPink : HudTokens.colViolet))
                }

                StyledText {
                    text: Translation.tr("Battery & Power")
                    font.family: Typo.header.fontFamily
                    font.pixelSize: Typo.header.pixelSize
                    font.weight: Typo.header.weight
                    color: HudTokens.colText
                    Layout.fillWidth: true
                }

                RippleButton {
                    implicitWidth: 28
                    implicitHeight: 28
                    buttonRadius: HudTokens.radiusLarge
                    colBackground: "transparent"
                    colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18)
                    colRipple: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25)
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "close"
                        iconSize: 16
                        color: parent.hovered ? HudTokens.colPink : HudTokens.colMuted
                    }
                    onClicked: root.hide()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: statusCol.implicitHeight + 16
                radius: HudTokens.radiusMedium
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
                border.width: 1
                border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)

                Rectangle {
                    visible: Effects.bevel
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                    height: 1
                    radius: HudTokens.radiusMedium
                    color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
                }
                Rectangle {
                    visible: Effects.bevel
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
                    height: 1
                    radius: HudTokens.radiusMedium
                    color: ColorUtils.applyAlpha(HudTokens.colBlack, HudTokens.alpha40)
                }


                // Battery level and charge health metrics
                ColumnLayout {
                    id: statusCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 8
                    }
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        StyledText {
                            text: `${Math.round(Battery.percentage * 100)}%`
                            font.family: Typo.display.fontFamily
                            font.pixelSize: Typo.display.pixelSize
                            font.weight: Typo.display.weight
                            font.features: Typo.display.features
                            color: Battery.isLow ? HudTokens.colPink : (Battery.isCharging ? HudTokens.colCyan : HudTokens.colText)
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            implicitHeight: 24
                            implicitWidth: stateText.implicitWidth + 16
                            radius: HudTokens.radiusMedium
                            color: {
                                if (Battery.isCharging) return ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18);
                                if (Battery.isPluggedNotCharging) return ColorUtils.applyAlpha(HudTokens.colBlue, HudTokens.alpha18);
                                if (Battery.isLow) return ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18);
                                return ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12);
                            }
                            border.width: 1
                            border.color: {
                                if (Battery.isCharging) return HudTokens.colCyan;
                                if (Battery.isPluggedNotCharging) return HudTokens.colBlue;
                                if (Battery.isLow) return HudTokens.colPink;
                                return ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25);
                            }

                            StyledText {
                                id: stateText
                                anchors.centerIn: parent
                                text: Battery.stateDescription
                                font.family: Typo.label.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                font.weight: Font.DemiBold
                                color: {
                                    if (Battery.isCharging) return HudTokens.colCyan;
                                    if (Battery.isPluggedNotCharging) return HudTokens.colBlue;
                                    if (Battery.isLow) return HudTokens.colPink;
                                    return HudTokens.colText;
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: battTrack
                        Layout.fillWidth: true
                        implicitHeight: 8
                        radius: HudTokens.radiusSmall
                        color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
                        border.width: 1
                        border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)
                        clip: true

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.max(4, parent.width * Math.min(1.0, Math.max(0.04, Battery.percentage)))
                            radius: HudTokens.radiusSmall
                            color: {
                                if (Battery.isLow) return HudTokens.colPink;
                                if (Battery.isCharging) return HudTokens.colCyan;
                                if (Battery.isPluggedNotCharging) return HudTokens.colBlue;
                                return HudTokens.colViolet;
                            }
                            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutQuad } }

                            Rectangle {
                                visible: Effects.shimmer
                                anchors.fill: parent
                                radius: HudTokens.radiusSmall
                                color: "transparent"
                                clip: true
                                Rectangle {
                                    id: battSweep
                                    width: 30
                                    height: parent.height * 2
                                    rotation: -30
                                    anchors.verticalCenter: parent.verticalCenter
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: "transparent" }
                                        GradientStop { position: 0.5; color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12) }
                                        GradientStop { position: 1.0; color: "transparent" }
                                    }
                                    // Keep the same sweep speed and period. Rest while clipped.
                                    readonly property real finishX: Math.min(battTrack.width + 30, parent.width + 6)
                                    readonly property int sweepMs: Math.round(6000 * (finishX + 30) / (battTrack.width + 60))
                                    SequentialAnimation on x {
                                        running: root.visible && Effects.shimmer && !Effects.animationsDisabled
                                        loops: Animation.Infinite
                                        NumberAnimation { from: -30; to: battSweep.finishX; duration: battSweep.sweepMs }
                                        PauseAnimation { duration: 6000 - battSweep.sweepMs }
                                    }
                                }
                            }
                        }

                        Row {
                            anchors.fill: parent
                            spacing: (parent.width - 4) / 4
                            Repeater {
                                model: 3
                                Rectangle {
                                    width: 1
                                    height: parent.height
                                    color: HudTokens.colWhite
                                    opacity: 0.20
                                }
                            }
                        }
                    }

                    Item {
                        id: battSparkline
                        Layout.fillWidth: true
                        implicitHeight: 24
                        clip: true

                        property var samples: [Battery.percentage, Battery.percentage, Battery.percentage, Battery.percentage, Battery.percentage]

                        Connections {
                            target: Battery
                            function onPercentageChanged() {
                                var arr = battSparkline.samples.slice();
                                arr.push(Battery.percentage);
                                if (arr.length > 20) arr.shift();
                                battSparkline.samples = arr;
                                sparklinePolyline.rebuild();
                            }
                        }

                        Shape {
                            id: sparklineShape
                            anchors.fill: parent

                            ShapePath {
                                id: sparklinePath
                                strokeWidth: 1.5
                                strokeColor: Battery.isCharging ? HudTokens.colCyan : (Battery.isLow ? HudTokens.colPink : HudTokens.colViolet)
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin

                                PathPolyline {
                                    id: sparklinePolyline
                                    function buildPoints() {
                                        var s = battSparkline.samples;
                                        if (!s || s.length === 0) return [];
                                        var w = battSparkline.width;
                                        var h = battSparkline.height;
                                        if (w <= 0 || h <= 0) return [];
                                        var pts = [];
                                        var step = s.length > 1 ? w / (s.length - 1) : w;
                                        for (var i = 0; i < s.length; i++) {
                                            var px = i * step;
                                            var py = h - Math.max(2, Math.min(h - 2, s[i] * h));
                                            pts.push(Qt.point(px, py));
                                        }
                                        return pts;
                                    }
                                    path: buildPoints()
                                    function rebuild() {
                                        path = buildPoints();
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            StyledText {
                                text: Battery.isCharging ? Translation.tr("Time to Full") : Translation.tr("Time Remaining")
                                font.family: Typo.label.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                color: HudTokens.colMuted
                            }
                            StyledText {
                                text: {
                                    function formatTime(seconds) {
                                        if (!seconds || seconds <= 0) return "--:--";
                                        var h = Math.floor(seconds / 3600);
                                        var m = Math.floor((seconds % 3600) / 60);
                                        return h > 0 ? `${h}h ${m}m` : `${m}m`;
                                    }
                                    return Battery.isCharging ? formatTime(Battery.timeToFull) : formatTime(Battery.timeToEmpty);
                                }
                                font.family: Typo.value.fontFamily
                                font.pixelSize: Typo.value.pixelSize
                                font.weight: Typo.value.weight
                                font.features: Typo.value.features
                                color: HudTokens.colText
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            StyledText {
                                text: Battery.isCharging ? Translation.tr("Charge Rate") : Translation.tr("Discharge Rate")
                                font.family: Typo.label.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                color: HudTokens.colMuted
                            }
                            StyledText {
                                text: root.displayedWattage > 0.05 ? `${root.displayedWattage.toFixed(1)} W` : "0.0 W"
                                font.family: Typo.value.fontFamily
                                font.pixelSize: Typo.value.pixelSize
                                font.weight: Typo.value.weight
                                font.features: Typo.value.features
                                color: HudTokens.colText
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            StyledText {
                                text: Translation.tr("Battery Health")
                                font.family: Typo.label.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                color: HudTokens.colMuted
                            }
                            StyledText {
                                text: Battery.health > 0 ? `${Battery.health.toFixed(0)}%` : "Good"
                                font.family: Typo.value.fontFamily
                                font.pixelSize: Typo.value.pixelSize
                                font.weight: Typo.value.weight
                                font.features: Typo.value.features
                                color: HudTokens.colCyan
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                StyledText {

                // System power profile switcher
                text: Translation.tr("Power Profile")
                    font.family: Typo.value.fontFamily
                    font.pixelSize: Typo.value.pixelSize
                    font.weight: Typo.value.weight
                    color: HudTokens.colMuted
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    RippleButton {
                        id: powerSaverBtn
                        Layout.fillWidth: true
                        implicitHeight: 44
                        buttonRadius: HudTokens.radiusSmall
                        readonly property bool isActive: PowerProfiles.profile === PowerProfile.PowerSaver
                        colBackground: isActive ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18) : HudTokens.surfaceStep2
                        colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
                        colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)

                        Rectangle {
                            anchors.fill: parent
                            radius: HudTokens.radiusSmall
                            color: "transparent"
                            border.width: 1
                            border.color: powerSaverBtn.isActive ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)

                            Rectangle {
                                visible: Effects.bevel
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                                height: 1
                                radius: HudTokens.radiusSmall
                                color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
                            }
                        }

                        contentItem: ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 2
                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                text: "energy_savings_leaf"
                                iconSize: 16
                                color: powerSaverBtn.isActive ? HudTokens.colCyan : HudTokens.colNeutral
                            }
                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: Translation.tr("Saver")
                                font.family: Typo.label.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                font.weight: powerSaverBtn.isActive ? Font.Bold : Font.Normal
                                color: powerSaverBtn.isActive ? HudTokens.colCyan : HudTokens.colText
                            }
                        }

                        onClicked: {
                            PowerProfiles.profile = PowerProfile.PowerSaver;
                            Quickshell.execDetached(["powerprofilesctl", "set", "power-saver"]);
                        }
                    }

                    RippleButton {
                        id: balancedBtn
                        Layout.fillWidth: true
                        implicitHeight: 44
                        buttonRadius: HudTokens.radiusSmall
                        readonly property bool isActive: PowerProfiles.profile === PowerProfile.Balanced
                        colBackground: isActive ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18) : HudTokens.surfaceStep2
                        colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
                        colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)

                        Rectangle {
                            anchors.fill: parent
                            radius: HudTokens.radiusSmall
                            color: "transparent"
                            border.width: 1
                            border.color: balancedBtn.isActive ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)

                            Rectangle {
                                visible: Effects.bevel
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                                height: 1
                                radius: HudTokens.radiusSmall
                                color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
                            }
                        }

                        contentItem: ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 2
                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                text: "airwave"
                                iconSize: 16
                                color: balancedBtn.isActive ? HudTokens.colCyan : HudTokens.colNeutral
                            }
                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: Translation.tr("Balanced")
                                font.family: Typo.label.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                font.weight: balancedBtn.isActive ? Font.Bold : Font.Normal
                                color: balancedBtn.isActive ? HudTokens.colCyan : HudTokens.colText
                            }
                        }

                        onClicked: {
                            PowerProfiles.profile = PowerProfile.Balanced;
                            Quickshell.execDetached(["powerprofilesctl", "set", "balanced"]);
                        }
                    }

                    RippleButton {
                        id: perfBtn
                        Layout.fillWidth: true
                        implicitHeight: 44
                        buttonRadius: HudTokens.radiusSmall
                        readonly property bool isActive: PowerProfiles.profile === PowerProfile.Performance
                        colBackground: isActive ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18) : HudTokens.surfaceStep2
                        colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
                        colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)

                        Rectangle {
                            anchors.fill: parent
                            radius: HudTokens.radiusSmall
                            color: "transparent"
                            border.width: 1
                            border.color: perfBtn.isActive ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)

                            Rectangle {
                                visible: Effects.bevel
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                                height: 1
                                radius: HudTokens.radiusSmall
                                color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
                            }
                        }

                        contentItem: ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 2
                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                text: "local_fire_department"
                                iconSize: 16
                                color: perfBtn.isActive ? HudTokens.colCyan : HudTokens.colNeutral
                            }
                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: Translation.tr("Performance")
                                font.family: Typo.label.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                font.weight: perfBtn.isActive ? Font.Bold : Font.Normal
                                color: perfBtn.isActive ? HudTokens.colCyan : HudTokens.colText
                            }
                        }

                        onClicked: {
                            PowerProfiles.profile = PowerProfile.Performance;
                            Quickshell.execDetached(["powerprofilesctl", "set", "performance"]);
                        }
                    }
                }
            }
        }
    }

        Shape {
            id: popupArrow
            anchors.right: mainContainer.left
            anchors.rightMargin: -1
            rotation: 180
            anchors.bottom: mainContainer.bottom
            anchors.bottomMargin: 24
            width: 8
            height: 16

            ShapePath {
                strokeWidth: 1.0
                strokeColor: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)
                fillColor: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
                startX: 0; startY: 0
                PathLine { x: 8; y: 8 }
                PathLine { x: 0; y: 16 }
                PathLine { x: 0; y: 0 }
            }
        }
    }
}
