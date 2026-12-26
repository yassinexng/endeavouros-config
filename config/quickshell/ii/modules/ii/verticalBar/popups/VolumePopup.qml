// Audio volume and mixer popup
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

PanelWindow {
    id: root
    visible: GlobalStates.volumePopupOpen

    function hide() {
        GlobalStates.volumePopupOpen = false;
    }

    exclusiveZone: 0
    implicitWidth: 416
    implicitHeight: Math.min(640, mainContainer.implicitHeight)
    WlrLayershell.namespace: "quickshell:volumePopup"
    WlrLayershell.layer: WlrLayer.Top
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

    property bool outputDeviceMenuOpen: false
    property bool inputDeviceMenuOpen: false

    IpcHandler {
        target: "volumePopup"
        function toggle() {
            GlobalStates.volumePopupOpen = !GlobalStates.volumePopupOpen;
        }
        function open() {
            GlobalStates.volumePopupOpen = true;
        }
        function close() {
            GlobalStates.volumePopupOpen = false;
        }
    }

    Item {
        id: popupContent
        width: 410
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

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
            anchors.fill: parent
            radius: HudTokens.radiusLarge
            color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
            border.width: 1
            border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
            gradient: Gradient {
                GradientStop { position: 0.0; color: ColorUtils.applyAlpha(HudTokens.surfaceStep1, HudTokens.alpha88) }
                GradientStop { position: 1.0; color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88) }
            }
            clip: true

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

        implicitHeight: columnContent.implicitHeight + 32

        ColumnLayout {
            id: columnContent
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 16
            }
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                MaterialSymbol {
                    text: Audio.sink?.audio?.muted ? "volume_off" : "volume_up"
                    iconSize: 22
                    color: Audio.sink?.audio?.muted ? HudTokens.colPink : HudTokens.colCyan
                }

                StyledText {
                    text: Translation.tr("Volume & Sound")
                    font.family: Typo.header.fontFamily
                    font.pixelSize: Typo.header.pixelSize
                    font.weight: Typo.header.weight
                    color: HudTokens.colTextHigh
                    Layout.fillWidth: true
                }

                MouseArea {
                    width: 28
                    height: 28
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["bash", "-c", `${Config.options.apps.volumeMixer}`]);
                        root.hide();
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: HudTokens.radiusSmall
                        color: parent.containsMouse ? ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40) : "transparent"
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "tune"
                            iconSize: 18
                            color: HudTokens.colNeutral
                        }
                    }
                }

                MouseArea {
                    width: 28
                    height: 28
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.hide()

                    Rectangle {
                        anchors.fill: parent
                        radius: HudTokens.radiusSmall
                        color: parent.containsMouse ? ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40) : "transparent"
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "close"
                            iconSize: 18
                            color: HudTokens.colDim
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 330
                    radius: HudTokens.radiusMedium
                    color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
                    border.width: 1
                    border.color: Audio.sink?.audio?.muted ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha40) : ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40)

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

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            MaterialSymbol {
                                text: Audio.sink?.audio?.muted ? "volume_off" : "headphones"
                                iconSize: 16
                                color: Audio.sink?.audio?.muted ? HudTokens.colPink : HudTokens.colCyan
                            }

                            StyledText {
                                text: Translation.tr("Output")
                                font.family: Typo.value.fontFamily
                                font.pixelSize: Typo.value.pixelSize
                                font.weight: Font.Bold
                                color: HudTokens.colText
                                Layout.fillWidth: true
                            }

                            StyledText {
                                text: Audio.sink?.audio?.muted
                                    ? Translation.tr("Muted")
                                    : `${Math.round((Audio.sink?.audio?.volume ?? 0) * 100)}%`
                                font.family: Typo.mono.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                font.features: Typo.mono.features
                                font.weight: Font.Bold
                                color: Audio.sink?.audio?.muted ? HudTokens.colPink : HudTokens.colCyan
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            PopupRow {
                                Layout.fillWidth: true
                                iconName: "headphones"
                                title: Audio.friendlyDeviceName(Audio.sink) || Translation.tr("Default Output")
                                subtitle: Translation.tr("Output Device")
                                active: true
                                activeColor: HudTokens.colCyan
                                trailingContent: MaterialSymbol {
                                    text: root.outputDeviceMenuOpen ? "expand_less" : "expand_more"
                                    iconSize: 18
                                    color: HudTokens.colNeutral
                                }
                                onClicked: root.outputDeviceMenuOpen = !root.outputDeviceMenuOpen
                            }

                            ColumnLayout {
                                visible: root.outputDeviceMenuOpen
                                Layout.fillWidth: true
                                spacing: 2
                                Repeater {
                                    model: Audio.outputDevices
                                    delegate: PopupRow {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        iconName: "speaker"
                                        title: Audio.friendlyDeviceName(modelData)
                                        active: modelData && Pipewire.defaultAudioSink && modelData.id === Pipewire.defaultAudioSink.id
                                        activeColor: HudTokens.colCyan
                                        onClicked: {
                                            Audio.setDefaultSink(modelData);
                                            root.outputDeviceMenuOpen = false;
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            id: sinkVerticalSlider
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            readonly property real val: Math.max(0, Math.min(1.0, Audio.sink?.audio?.volume ?? 0))

                            ColumnLayout {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.right: sinkTrack.left
                                anchors.rightMargin: 6
                                spacing: 0

                                StyledText {
                                    text: "100"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                                Item { Layout.fillHeight: true }
                                StyledText {
                                    text: "75"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                                Item { Layout.fillHeight: true }
                                StyledText {
                                    text: "50"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                                Item { Layout.fillHeight: true }
                                StyledText {
                                    text: "25"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                                Item { Layout.fillHeight: true }
                                StyledText {
                                    text: "0"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                            }

                            Rectangle {
                                id: sinkTrack
                                width: 28
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.horizontalCenterOffset: 12
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                radius: HudTokens.radiusMedium
                                color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
                                border.width: 1
                                border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)
                                clip: true

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    height: parent.height * sinkVerticalSlider.val
                                    radius: HudTokens.radiusMedium
                                    gradient: Gradient {
                                        orientation: Gradient.Vertical
                                        GradientStop { position: 0.0; color: Audio.sink?.audio?.muted ? HudTokens.colPink : HudTokens.colCyan }
                                        GradientStop { position: 1.0; color: Audio.sink?.audio?.muted ? HudTokens.colBackground : ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40) }
                                    }
                                    Behavior on height { NumberAnimation { duration: 60 } }

                                    Rectangle {
                                        visible: Effects.shimmer && !(Audio.sink && Audio.sink.audio && Audio.sink.audio.muted)
                                        anchors.fill: parent
                                        radius: HudTokens.radiusMedium
                                        color: "transparent"
                                        clip: true
                                        Rectangle {
                                            width: parent.width * 2
                                            height: 14
                                            rotation: -30
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            gradient: Gradient {
                                                GradientStop { position: 0.0; color: "transparent" }
                                                GradientStop { position: 0.5; color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12) }
                                                GradientStop { position: 1.0; color: "transparent" }
                                            }
                                            NumberAnimation on y {
                                                running: root.visible && Effects.shimmer && !(Audio.sink && Audio.sink.audio && Audio.sink.audio.muted) && !Effects.animationsDisabled
                                                from: -20
                                                to: sinkTrack.height + 20
                                                duration: 5000
                                                loops: Animation.Infinite
                                            }
                                        }
                                    }
                                }

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    spacing: (parent.height - 8 - 4) / 4
                                    Repeater {
                                        model: 5
                                        Rectangle {
                                            width: parent.width
                                            height: 1
                                            color: HudTokens.colWhite
                                            opacity: 0.40
                                        }
                                    }
                                }

                                Rectangle {
                                    id: sinkKnob
                                    width: (!Effects.animationsDisabled && (sinkSliderMouse.containsMouse || sinkSliderMouse.pressed)) ? 28 : 24
                                    height: (!Effects.animationsDisabled && (sinkSliderMouse.containsMouse || sinkSliderMouse.pressed)) ? 10 : 8
                                    radius: HudTokens.radiusTiny
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: Math.max(2, Math.min(parent.height - height - 2, (parent.height * (1.0 - sinkVerticalSlider.val)) - (height / 2)))
                                    color: (sinkSliderMouse.pressed) ? HudTokens.colCyan : HudTokens.colWhite
                                    Behavior on width { NumberAnimation { duration: Effects.duration(100); easing.type: Easing.OutQuart } }
                                    Behavior on height { NumberAnimation { duration: Effects.duration(100); easing.type: Easing.OutQuart } }
                                    Behavior on color { ColorAnimation { duration: Effects.duration(100) } }
                                }
                            }

                            MouseArea {
                                id: sinkSliderMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor

                                function applyY(mouseY) {
                                    if (Audio.sink?.audio) {
                                        const clampedY = Math.max(0, Math.min(height, mouseY));
                                        const ratio = 1.0 - (clampedY / height);
                                        Audio.sink.audio.volume = Math.max(0, Math.min(1.0, ratio));
                                        if (Audio.sink.audio.muted && ratio > 0) {
                                            Audio.sink.audio.muted = false;
                                        }
                                    }
                                }

                                onClicked: mouse => applyY(mouse.y)
                                onPositionChanged: mouse => {
                                    if (pressed) applyY(mouse.y);
                                }
                                onWheel: event => {
                                    if (event.angleDelta.y > 0) Audio.incrementVolume();
                                    else Audio.decrementVolume();
                                }
                            }
                        }

                        RippleButton {
                            Layout.fillWidth: true
                            implicitHeight: 32
                            buttonRadius: HudTokens.radiusSmall
                            colBackground: Audio.sink?.audio?.muted ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25) : ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60)
                            colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
                            colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40)

                            contentItem: RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialSymbol {
                                    text: Audio.sink?.audio?.muted ? "volume_off" : "volume_up"
                                    iconSize: 16
                                    color: Audio.sink?.audio?.muted ? HudTokens.colPink : HudTokens.colCyan
                                }
                                StyledText {
                                    text: Audio.sink?.audio?.muted ? Translation.tr("Unmute") : Translation.tr("Mute")
                                    font.family: Typo.label.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.weight: Font.DemiBold
                                    color: Audio.sink?.audio?.muted ? HudTokens.colPink : HudTokens.colTextHigh
                                }
                            }
                            onClicked: Audio.toggleMute()
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 330
                    radius: HudTokens.radiusMedium
                    color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
                    border.width: 1
                    border.color: Audio.source?.audio?.muted ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha40) : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha40)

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

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            MaterialSymbol {
                                text: Audio.source?.audio?.muted ? "mic_off" : "mic"
                                iconSize: 16
                                color: Audio.source?.audio?.muted ? HudTokens.colPink : HudTokens.colViolet
                            }

                            StyledText {
                                text: Translation.tr("Input")
                                font.family: Typo.value.fontFamily
                                font.pixelSize: Typo.value.pixelSize
                                font.weight: Font.Bold
                                color: HudTokens.colText
                                Layout.fillWidth: true
                            }

                            StyledText {
                                text: Audio.source?.audio?.muted
                                    ? Translation.tr("Muted")
                                    : `${Math.round((Audio.source?.audio?.volume ?? 0) * 100)}%`
                                font.family: Typo.value.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                font.features: Typo.value.features
                                font.weight: Font.Bold
                                color: Audio.source?.audio?.muted ? HudTokens.colPink : HudTokens.colViolet
                            }
                        }

                        StyledComboBox {
                            Layout.fillWidth: true
                            model: Audio.inputDevices.map(node => Audio.friendlyDeviceName(node))
                            currentIndex: Math.max(0, Audio.inputDevices.findIndex(item => item.id === Pipewire.defaultAudioSource?.id))
                            onActivated: index => {
                                const item = Audio.inputDevices[index];
                                if (item) Audio.setDefaultSource(item);
                            }
                        }

                        Item {
                            id: sourceVerticalSlider
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            readonly property real val: Math.max(0, Math.min(1.0, Audio.source?.audio?.volume ?? 0))

                            ColumnLayout {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.right: sourceTrack.left
                                anchors.rightMargin: 6
                                spacing: 0

                                StyledText {
                                    text: "100"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                                Item { Layout.fillHeight: true }
                                StyledText {
                                    text: "75"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                                Item { Layout.fillHeight: true }
                                StyledText {
                                    text: "50"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                                Item { Layout.fillHeight: true }
                                StyledText {
                                    text: "25"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                                Item { Layout.fillHeight: true }
                                StyledText {
                                    text: "0"
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                            }

                            Rectangle {
                                id: sourceTrack
                                width: 28
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.horizontalCenterOffset: 12
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                radius: HudTokens.radiusMedium
                                color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
                                border.width: 1
                                border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)
                                clip: true

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    height: parent.height * sourceVerticalSlider.val
                                    radius: HudTokens.radiusMedium
                                    gradient: Gradient {
                                        orientation: Gradient.Vertical
                                        GradientStop { position: 0.0; color: Audio.source?.audio?.muted ? HudTokens.colPink : HudTokens.colViolet }
                                        GradientStop { position: 1.0; color: Audio.source?.audio?.muted ? HudTokens.colBackground : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha40) }
                                    }
                                    Behavior on height { NumberAnimation { duration: 60 } }

                                    Rectangle {
                                        visible: Effects.shimmer && !Audio.source?.audio?.muted
                                        anchors.fill: parent
                                        radius: HudTokens.radiusMedium
                                        color: "transparent"
                                        clip: true
                                        Rectangle {
                                            width: parent.width * 2
                                            height: 14
                                            rotation: -30
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            gradient: Gradient {
                                                GradientStop { position: 0.0; color: "transparent" }
                                                GradientStop { position: 0.5; color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12) }
                                                GradientStop { position: 1.0; color: "transparent" }
                                            }
                                            NumberAnimation on y {
                                                running: root.visible && Effects.shimmer && !Audio.source?.audio?.muted && !Effects.animationsDisabled
                                                from: -20
                                                to: sourceTrack.height + 20
                                                duration: 6000
                                                loops: Animation.Infinite
                                            }
                                        }
                                    }
                                }

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    spacing: (parent.height - 8 - 4) / 4
                                    Repeater {
                                        model: 5
                                        Rectangle {
                                            width: parent.width
                                            height: 1
                                            color: HudTokens.colWhite
                                            opacity: 0.18
                                        }
                                    }
                                }

                                Rectangle {
                                    id: sourceKnob
                                    width: (!Effects.animationsDisabled && (sourceSliderMouse.containsMouse || sourceSliderMouse.pressed)) ? 28 : 24
                                    height: (!Effects.animationsDisabled && (sourceSliderMouse.containsMouse || sourceSliderMouse.pressed)) ? 10 : 8
                                    radius: HudTokens.radiusTiny
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: Math.max(2, Math.min(parent.height - height - 2, (parent.height * (1.0 - sourceVerticalSlider.val)) - (height / 2)))
                                    color: (sourceSliderMouse.pressed) ? HudTokens.colPink : HudTokens.colWhite
                                    Behavior on width { NumberAnimation { duration: Effects.duration(100); easing.type: Easing.OutQuart } }
                                    Behavior on height { NumberAnimation { duration: Effects.duration(100); easing.type: Easing.OutQuart } }
                                    Behavior on color { ColorAnimation { duration: Effects.duration(100) } }
                                }
                            }

                            MouseArea {
                                id: sourceSliderMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor

                                function applyY(mouseY) {
                                    if (Audio.source?.audio) {
                                        const clampedY = Math.max(0, Math.min(height, mouseY));
                                        const ratio = 1.0 - (clampedY / height);
                                        Audio.source.audio.volume = Math.max(0, Math.min(1.0, ratio));
                                        if (Audio.source.audio.muted && ratio > 0) {
                                            Audio.source.audio.muted = false;
                                        }
                                    }
                                }

                                onClicked: mouse => applyY(mouse.y)
                                onPositionChanged: mouse => {
                                    if (pressed) applyY(mouse.y);
                                }
                                onWheel: event => {
                                    if (Audio.source?.audio) {
                                        const delta = event.angleDelta.y > 0 ? 0.02 : -0.02;
                                        Audio.source.audio.volume = Math.max(0, Math.min(1.0, Audio.source.audio.volume + delta));
                                    }
                                }
                            }
                        }

                        RippleButton {
                            Layout.fillWidth: true
                            implicitHeight: 32
                            buttonRadius: HudTokens.radiusSmall
                            colBackground: Audio.source?.audio?.muted ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25) : ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60)
                            colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
                            colRipple: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha40)

                            contentItem: RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialSymbol {
                                    text: Audio.source?.audio?.muted ? "mic_off" : "mic"
                                    iconSize: 16
                                    color: Audio.source?.audio?.muted ? HudTokens.colPink : HudTokens.colViolet
                                }
                                StyledText {
                                    text: Audio.source?.audio?.muted ? Translation.tr("Unmute") : Translation.tr("Mute")
                                    font.family: Typo.label.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.weight: Font.DemiBold
                                    color: Audio.source?.audio?.muted ? HudTokens.colPink : HudTokens.colText
                                }
                            }
                            onClicked: Audio.toggleMicMute()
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
            anchors.bottomMargin: HudTokens.gapsOut + 1 + 9 + 3.5 * 38 - root.margins.bottom - height / 2
            width: 8
            height: 16

            ShapePath {
                strokeWidth: 1.0
                strokeColor: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
                fillColor: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
                startX: 0; startY: 0
                PathLine { x: 8; y: 8 }
                PathLine { x: 0; y: 16 }
                PathLine { x: 0; y: 0 }
            }
        }
    }
}
