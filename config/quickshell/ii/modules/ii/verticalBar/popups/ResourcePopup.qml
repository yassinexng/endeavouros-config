// System resource usage popup
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

PanelWindow {
    id: root
    visible: GlobalStates.resourcePopupOpen

    function hide() {
        GlobalStates.resourcePopupOpen = false;
    }

    exclusiveZone: 0
    implicitWidth: 360
    implicitHeight: mainContainer.implicitHeight
    WlrLayershell.namespace: "quickshell:resourcePopup"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    anchors {
        right: true
        bottom: true
    }
    margins {
        right: 58
        bottom: 56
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
        target: "resourcePopup"
        function toggle() {
            GlobalStates.resourcePopupOpen = !GlobalStates.resourcePopupOpen;
        }
        function open() {
            GlobalStates.resourcePopupOpen = true;
        }
        function close() {
            root.hide();
        }
    }

    Item {
        id: popupContent
        width: 350
        implicitHeight: mainContainer.implicitHeight
        height: implicitHeight
        anchors.left: parent.left
        anchors.top: parent.top

        scale: root.visible ? 1.0 : 0.97
        opacity: root.visible ? 1.0 : 0.0
        transformOrigin: Item.BottomRight
        Behavior on scale { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        Behavior on opacity { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }

        transform: Translate {
            x: root.visible ? 0 : 4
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
            border.color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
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
                        text: "developer_board"
                        iconSize: 22
                        color: HudTokens.colBlue
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        StyledText {
                            text: "System Resources"
                            font.family: Typo.header.fontFamily
                            font.pixelSize: Typo.header.pixelSize
                            font.weight: Typo.header.weight
                            color: HudTokens.colText
                        }

                        StyledText {
                            text: "Live Monitor & Optimization"
                            font.pixelSize: Typo.label.pixelSize
                            color: HudTokens.colDim
                        }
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
                    height: 1
                    color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha4)
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: cpuCol.implicitHeight + 16
                    radius: HudTokens.radiusMedium
                    color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)


                        // CPU, memory and GPU hardware metrics
                        ColumnLayout {
                        id: cpuCol
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            margins: 10
                        }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            MaterialSymbol {
                                text: "speed"
                                iconSize: 18
                                color: HudTokens.colBlue
                            }

                            StyledText {
                                text: "CPU Utilization"
                                font.weight: Font.Medium
                                font.pixelSize: Typo.title.pixelSize
                                color: HudTokens.colText
                                Layout.fillWidth: true
                            }

                            StyledText {
                                text: Math.round(ResourceUsage.cpuUsage * 100) + "%"
                                font.weight: Font.Bold
                                font.pixelSize: Typo.header.pixelSize
                                color: ResourceUsage.cpuUsage > 0.8 ? HudTokens.colPink : HudTokens.colBlue
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 6
                            radius: HudTokens.radiusTiny
                            color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)

                            Rectangle {
                                width: Math.max(6, Math.min(parent.width, parent.width * ResourceUsage.cpuUsage))
                                height: parent.height
                                radius: HudTokens.radiusTiny
                                color: ResourceUsage.cpuUsage > 0.8 ? HudTokens.colPink : HudTokens.colBlue
                                Behavior on width { NumberAnimation { duration: Effects.duration(250); easing.type: Easing.OutQuad } }
                            }
                        }

                        RippleButton {
                            Layout.fillWidth: true
                            implicitHeight: 30
                            buttonRadius: HudTokens.radiusSmall
                            colBackground: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)
                            colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
                            colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40)

                            contentItem: RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialSymbol {
                                    text: "bolt"
                                    iconSize: 15
                                    color: HudTokens.colBlue
                                }
                                StyledText {
                                    text: "Free & Optimize CPU"
                                    font.weight: Font.Medium
                                    font.pixelSize: Typo.label.pixelSize
                                    color: HudTokens.colBlue
                                }
                            }

                            onClicked: {
                                Quickshell.execDetached([(Quickshell.env("HOME") || "") + "/.local/bin/free-system-resources", "--cpu"]);
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: ramCol.implicitHeight + 16
                    radius: HudTokens.radiusMedium
                    color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)


                        // Resource management action triggers
                        ColumnLayout {
                        id: ramCol
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            margins: 10
                        }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            MaterialSymbol {
                                text: "memory"
                                iconSize: 18
                                color: HudTokens.colViolet
                            }

                            StyledText {
                                text: "Memory (RAM)"
                                font.weight: Font.Medium
                                font.pixelSize: Typo.title.pixelSize
                                color: HudTokens.colText
                                Layout.fillWidth: true
                            }

                            StyledText {
                                text: Math.round(ResourceUsage.memoryUsedPercentage * 100) + "%"
                                font.weight: Font.Bold
                                font.pixelSize: Typo.header.pixelSize
                                color: ResourceUsage.memoryUsedPercentage > 0.85 ? HudTokens.colPink : HudTokens.colViolet
                            }
                        }

                        StyledText {
                            text: (ResourceUsage.memoryUsed / 1048576).toFixed(1) + " GB used / " + (ResourceUsage.memoryTotal / 1048576).toFixed(1) + " GB total"
                            font.pixelSize: Typo.label.pixelSize
                            color: HudTokens.colDim
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 6
                            radius: HudTokens.radiusTiny
                            color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)

                            Rectangle {
                                width: Math.max(6, Math.min(parent.width, parent.width * ResourceUsage.memoryUsedPercentage))
                                height: parent.height
                                radius: HudTokens.radiusTiny
                                color: ResourceUsage.memoryUsedPercentage > 0.85 ? HudTokens.colPink : HudTokens.colViolet
                                Behavior on width { NumberAnimation { duration: Effects.duration(250); easing.type: Easing.OutQuad } }
                            }
                        }

                        RippleButton {
                            Layout.fillWidth: true
                            implicitHeight: 30
                            buttonRadius: HudTokens.radiusSmall
                            colBackground: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)
                            colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
                            colRipple: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha40)

                            contentItem: RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialSymbol {
                                    text: "cleaning_services"
                                    iconSize: 15
                                    color: HudTokens.colViolet
                                }
                                StyledText {
                                    text: "Reclaim RAM & Caches"
                                    font.weight: Font.Medium
                                    font.pixelSize: Typo.label.pixelSize
                                    color: HudTokens.colViolet
                                }
                            }

                            onClicked: {
                                Quickshell.execDetached([(Quickshell.env("HOME") || "") + "/.local/bin/free-system-resources", "--ram"]);
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: gpuCol.implicitHeight + 16
                    radius: HudTokens.radiusMedium
                    color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)

                    ColumnLayout {
                        id: gpuCol
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            margins: 10
                        }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            MaterialSymbol {
                                text: "videogame_asset"
                                iconSize: 18
                                color: HudTokens.colCyan
                            }

                            StyledText {
                                text: "GPU Acceleration"
                                font.weight: Font.Medium
                                font.pixelSize: Typo.title.pixelSize
                                color: HudTokens.colText
                                Layout.fillWidth: true
                            }

                            StyledText {
                                text: Math.round(ResourceUsage.gpuUsage * 100) + "%"
                                font.weight: Font.Bold
                                font.pixelSize: Typo.header.pixelSize
                                color: HudTokens.colCyan
                            }
                        }

                        StyledText {
                            text: "dGPU: " + ResourceUsage.gpuStatus + " · " + ResourceUsage.gpuFreqMhz + " MHz · " + ResourceUsage.gpuMemUsedMb + " MiB"
                            font.pixelSize: Typo.label.pixelSize
                            color: HudTokens.colDim
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 6
                            radius: HudTokens.radiusTiny
                            color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)

                            Rectangle {
                                width: Math.max(6, Math.min(parent.width, parent.width * ResourceUsage.gpuUsage))
                                height: parent.height
                                radius: HudTokens.radiusTiny
                                color: HudTokens.colCyan
                                Behavior on width { NumberAnimation { duration: Effects.duration(250); easing.type: Easing.OutQuad } }
                            }
                        }

                        RippleButton {
                            Layout.fillWidth: true
                            implicitHeight: 30
                            buttonRadius: HudTokens.radiusSmall
                            colBackground: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)
                            colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
                            colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40)

                            contentItem: RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialSymbol {
                                    text: "ac_unit"
                                    iconSize: 15
                                    color: HudTokens.colCyan
                                }
                                StyledText {
                                    text: "Sleep & Trim GPU"
                                    font.weight: Font.Medium
                                    font.pixelSize: Typo.label.pixelSize
                                    color: HudTokens.colCyan
                                }
                            }

                            onClicked: {
                                Quickshell.execDetached([(Quickshell.env("HOME") || "") + "/.local/bin/free-system-resources", "--gpu"]);
                            }
                        }
                    }
                }
            }
        }

        Shape {
            id: popupArrow
            anchors.left: mainContainer.right
            anchors.leftMargin: -1
            anchors.bottom: mainContainer.bottom
            anchors.bottomMargin: 32
            width: 8
            height: 16

            ShapePath {
                strokeWidth: 1.0
                strokeColor: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
                fillColor: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
                startX: 0; startY: 0
                PathLine { x: 8; y: 8 }
                PathLine { x: 0; y: 16 }
                PathLine { x: 0; y: 0 }
            }
        }
    }
}
