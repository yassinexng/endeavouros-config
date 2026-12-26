// Vertical dock bar and button components
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.bar as Bar
import "popups" as DockPopups

Item {
    id: root

    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)

    implicitWidth: 54

    component DockButton: RippleButton {
        id: dockBtn
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 38
        implicitHeight: 38
        buttonRadius: 19
        property color glowColor: HudTokens.colCyan
        property color plateTintColor: "transparent"
        transform: Translate {
            x: !Effects.animationsDisabled && dockBtn.hovered ? -2 : 0
            Behavior on x { NumberAnimation { duration: Motion.glide; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.expressiveCurve } }
        }
        scale: down && !Effects.animationsDisabled ? 0.93 : 1
        Behavior on scale { NumberAnimation { duration: dockBtn.down ? 75 : Motion.glide; easing.type: Easing.OutQuart } }
        colBackground: toggled ? ColorUtils.applyAlpha(glowColor, 0.20) : ColorUtils.applyAlpha(plateTintColor, plateTintColor.a * 0.48)
        colBackgroundHover: ColorUtils.applyAlpha(glowColor, 0.16)
        colRipple: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha18)
        Rectangle {
            anchors.left: parent.left
            anchors.leftMargin: -4
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: dockBtn.toggled ? 20 : dockBtn.hovered ? 9 : 0
            color: dockBtn.glowColor
            radius: 2
            Behavior on height { NumberAnimation { duration: Motion.glide; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.expressiveCurve } }
        }
    }

    Rectangle {
        id: barBackground
        anchors.fill: parent
        anchors.leftMargin: 2
        anchors.rightMargin: 2
        radius: 25
        border.width: 1
        border.color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)

        gradient: Depth.surfaceGradient


        Rectangle {
            visible: false
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                leftMargin: 16
                topMargin: 1
            }
            height: 1
            color: Depth.bevelTop
        }

        Rectangle {
            visible: false
            anchors {
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                leftMargin: 16
                bottomMargin: 1
            }
            height: 1
            color: Depth.bevelBottom
        }
    }

    ColumnLayout {
        anchors {
            fill: parent
            topMargin: 8
            bottomMargin: 8
            leftMargin: 8
            rightMargin: 8
        }
        spacing: 8


        DockButton {
            id: devicesButton
            Accessible.name: "Connect to devices"
            toggled: devicesPopup.visible
            glowColor: HudTokens.colCyan
            plateTintColor: ColorUtils.applyAlpha(glowColor, HudTokens.alpha40)

            contentItem: Icon {
                anchors.centerIn: parent
                text: "devices"
                color: HudTokens.colCyan
                fadeDuration: 160
            }

            onClicked: devicesPopup.visible = !devicesPopup.visible
            DockPopups.DevicesPopup { id: devicesPopup; screen: root.screen ?? Quickshell.screens[0] }

            Bar.StyledPopup {
                hoverTarget: devicesPopup.visible ? null : devicesButton
                StyledText {
                    color: HudTokens.colWhite
                    text: "Connect to devices"
                }
            }
        }

        DockButton {
            id: cameraButton
            property bool isDeactivated: false
            property string stateFile: (Quickshell.env("XDG_STATE_HOME") || ((Quickshell.env("HOME") || "") + "/.local/state")) + "/noctalia-camera-state"

            function updateCameraState() {
                const txt = typeof cameraAuthFile.text === "function" ? cameraAuthFile.text() : cameraAuthFile.text;
                if (txt !== undefined && txt !== null && txt.length > 0) {
                    cameraButton.isDeactivated = (txt.trim() === "OFF");
                }
            }

            FileView {
                id: cameraAuthFile
                path: cameraButton.stateFile
                watchChanges: true
                onLoaded: cameraButton.updateCameraState()
                onFileChanged: reload()
            }

            Timer {
                id: cameraRefreshTimer
                interval: 250
                repeat: false
                onTriggered: cameraAuthFile.reload()
            }

            glowColor: cameraButton.isDeactivated ? HudTokens.colPink : HudTokens.colCyan
            plateTintColor: cameraButton.isDeactivated ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18) : "transparent"

            contentItem: Icon {
                anchors.centerIn: parent
                text: cameraButton.isDeactivated ? "videocam_off" : "videocam"
                fadeDuration: 160
            }

            onClicked: {
                Quickshell.execDetached([(Quickshell.env("HOME") || "") + "/.local/bin/noctalia-camera-toggle"]);
                cameraRefreshTimer.restart();
            }

            onHoveredChanged: {
                if (hovered) {
                    cameraAuthFile.reload();
                }
            }

            Bar.StyledPopup {
                hoverTarget: cameraButton
                StyledText {
                    color: HudTokens.colWhite
                    text: cameraButton.isDeactivated ? "Camera: Deactivated (Hardware Off)" : "Camera: Active (Hardware On)"
                }
            }
        }

        DockButton {
            id: micButton
            glowColor: Audio.source?.audio?.muted ? HudTokens.colPink : HudTokens.colCyan
            plateTintColor: Audio.source?.audio?.muted ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18) : "transparent"

            contentItem: Icon {
                anchors.centerIn: parent
                text: Audio.source?.audio?.muted ? "mic_off" : "mic"
                fadeDuration: 160
            }

            onClicked: Audio.toggleMicMute()
            altAction: () => Quickshell.execDetached([(Quickshell.env("HOME") || "") + "/.local/bin/noctalia-mic-toggle"])

            Bar.StyledPopup {
                hoverTarget: micButton
                StyledText {
                    color: HudTokens.colWhite
                    text: Audio.source?.audio?.muted ? "Microphone: Muted" : "Microphone: Active"
                }
            }
        }

        Item { implicitHeight: 4 }


        // Workspaces indicator and navigation
        Rectangle {
            id: workspacesCapsule
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 42
            implicitHeight: 156
            radius: 21
            color: HudTokens.surfaceStep2
            border.width: 0
            border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)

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

            property int wsTrigger: 0
            Connections {
                target: Hyprland.workspaces
                function onValuesChanged() { workspacesCapsule.wsTrigger++ }
            }
            Connections {
                target: Hyprland
                function onFocusedWorkspaceChanged() { workspacesCapsule.wsTrigger++ }
            }

            readonly property int activeWsId: Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1
            readonly property int wsGroupSize: 5
            readonly property int wsGroup: Math.floor((Math.max(1, activeWsId) - 1) / wsGroupSize)
            readonly property int wsGroupStart: wsGroup * wsGroupSize + 1
            readonly property int wsGroupEnd: wsGroupStart + wsGroupSize - 1

            readonly property var existingWsList: {
                workspacesCapsule.wsTrigger;
                let ids = [];
                let list = Hyprland.workspaces.values;
                for (let i = 0; i < list.length; i++) {
                    let ws = list[i];
                    let id = ws.id;
                    if (id >= 1 && id <= 15) {
                        if (ws.windows !== undefined && ws.windows === 0) continue;
                        ids.push(id);
                    }
                }
                return ids;
            }

            Behavior on implicitHeight {
                NumberAnimation { duration: Effects.duration(220); easing.type: Easing.OutQuart }
            }

            readonly property int activeSlotIndex: Math.max(0, Math.min(4, (activeWsId - 1) % wsGroupSize))

            onWsGroupChanged: {
                if (!Effects.animationsDisabled) {
                    groupFadeAnim.restart();
                }
            }


            NumberAnimation {
                id: groupFadeAnim
                target: workspacesItemsContainer
                property: "opacity"
                from: 0.0
                to: 1.0
                duration: Effects.duration(140)
                easing.type: Easing.OutQuart
            }

            Rectangle {
                id: activePill
                anchors.horizontalCenter: parent.horizontalCenter
                width: 34
                height: 28
                radius: 14
                color: HudTokens.colCyan
                y: 4 + workspacesCapsule.activeSlotIndex * 30
                z: 1

                Behavior on y {
                    enabled: !Effects.animationsDisabled
                    NumberAnimation {
                        duration: Motion.glide
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.expressiveCurve
                    }
                }

                Rectangle {
                    visible: Effects.bevel
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                    height: 1
                    radius: HudTokens.radiusSmall
                    color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha25)
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 2
                    height: parent.height + 2
                    radius: HudTokens.radiusSmall
                    color: "transparent"
                    border.width: 1
                    border.color: HudTokens.colCyan
                    opacity: (Effects.glow && !Effects.animationsDisabled) ? 0.40 : 0.0
                    visible: false
                }
            }

            Item {
                id: workspacesItemsContainer
                anchors.centerIn: parent
                width: 34
                height: 148
                z: 2

                WheelHandler {
                    onWheel: event => {
                        const targetDir = event.angleDelta.y > 0 ? "e-1" : "e+1";
                        Quickshell.execDetached(["sh", "-c", `hyprctl dispatch "hl.dsp.focus({ workspace = \\"${targetDir}\\" })" >/dev/null 2>&1`]);
                    }
                }

                Column {
                    id: workspacesCol
                    anchors.fill: parent
                    spacing: 2

                    Repeater {
                        model: workspacesCapsule.wsGroupSize
                        delegate: MouseArea {
                            id: wsSlot
                            readonly property int modelData: workspacesCapsule.wsGroupStart + index
                            required property int index
                            readonly property bool isActive: workspacesCapsule.activeWsId === wsSlot.modelData
                            readonly property bool hasWindows: workspacesCapsule.existingWsList.includes(wsSlot.modelData)

                            readonly property var workspaceApps: {
                                if (!wsSlot.containsMouse) return [];
                                workspacesCapsule.wsTrigger;
                                let list = HyprlandData.windowList;
                                let seen = ({});
                                let result = [];
                                if (!list) return result;
                                for (let i = 0; i < list.length; i++) {
                                    let win = list[i];
                                    if (win && win.workspace && win.workspace.id === wsSlot.modelData) {
                                        let cls = win["class"] || win["initialClass"] || "";
                                        if (!cls) continue;
                                        let key = cls.toLowerCase();
                                        if (!seen[key]) {
                                            seen[key] = true;
                                            let iconName = AppSearch.guessIcon(cls);
                                            let title = win["title"] || cls;
                                            result.push({
                                                appClass: cls,
                                                iconSource: Quickshell.iconPath(iconName, "image-missing"),
                                                title: title
                                            });
                                        }
                                    }
                                }
                                return result;
                            }

                            width: 34
                            height: 28
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: {
                                const wsId = wsSlot.modelData;
                                Quickshell.execDetached(["sh", "-c", `hyprctl dispatch "hl.dsp.focus({ workspace = ${wsId} })" >/dev/null 2>&1`]);
                            }

                            Rectangle {
                                id: occupancyBar
                                anchors.left: parent.left
                                anchors.leftMargin: 2
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: 10
                                radius: HudTokens.radiusHairline
                                color: HudTokens.colCyan
                                opacity: (!wsSlot.isActive && wsSlot.hasWindows) ? 0.45 : 0.0
                                visible: opacity > 0.01

                                Behavior on opacity {
                                    enabled: !Effects.animationsDisabled
                                    NumberAnimation {
                                        duration: 80
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            Row {
                                anchors.centerIn: parent
                                spacing: 4
                                scale: wsSlot.isActive
                                    ? ((!Effects.animationsDisabled && wsSlot.pressed) ? 0.92 : 1.0)
                                    : ((!Effects.animationsDisabled && wsSlot.pressed)
                                        ? 0.88
                                        : ((!Effects.animationsDisabled && wsSlot.containsMouse) ? 1.08 : 0.96))
                                Behavior on scale { NumberAnimation { duration: 75; easing.type: Easing.OutCubic } }

                                StyledText {
                                    id: wsNumeral
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: wsSlot.modelData
                                    font.pixelSize: 13
                                    font.features: { "tnum": 1 }
                                    font.family: "Inter"
                                    font.weight: wsSlot.isActive ? Font.Bold : (wsSlot.hasWindows ? Font.DemiBold : Font.Normal)
                                    color: wsSlot.isActive ? HudTokens.colBackground : (wsSlot.hasWindows ? HudTokens.colText : HudTokens.colMuted)
                                    Behavior on color { ColorAnimation { duration: 80 } }
                                }

                            }

                            Bar.StyledPopup {
                                hoverTarget: wsSlot
                                active: wsSlot.containsMouse && wsSlot.workspaceApps.length > 0
                                ColumnLayout {
                                    spacing: 4
                                    StyledText {
                                        text: `Workspace ${wsSlot.modelData}`
                                        font.weight: Font.Bold
                                        color: HudTokens.colCyan
                                    }
                                    Repeater {
                                        model: wsSlot.workspaceApps
                                        delegate: RowLayout {
                                            spacing: 6
                                            Item {
                                                width: 16
                                                height: 16
                                                IconImage {
                                                    anchors.fill: parent
                                                    source: modelData.iconSource
                                                }
                                            }
                                            StyledText {
                                                text: modelData.title.length > 28 ? (modelData.title.substring(0, 26) + "…") : modelData.title
                                                color: HudTokens.colWhite
                                                font.pixelSize: Typo.label.pixelSize
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8
            Layout.bottomMargin: 8
            implicitWidth: 32
            implicitHeight: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: HudTokens.colSurfaceHigh }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }



        // System status indicators and control toggles
        RippleButton {
            id: clockBtn
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 42
            implicitHeight: 70
            buttonRadius: HudTokens.radiusMedium
            colBackground: GlobalStates.calendarPopupOpen ? ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88) : "transparent"
            colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60)
            colRipple: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)

            onClicked: GlobalStates.calendarPopupOpen = !GlobalStates.calendarPopupOpen



            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 4
                height: parent.height + 4
                radius: HudTokens.radiusLarge
                color: "transparent"
                border.width: 1
                border.color: HudTokens.colCyan
                opacity: ((clockBtn.hovered || GlobalStates.calendarPopupOpen) && Effects.glow) ? 0.35 : 0
                visible: Effects.glow
                Behavior on opacity { NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart } }
            }

            Rectangle {
                anchors.fill: parent
                radius: HudTokens.radiusMedium
                color: "transparent"
                border.width: 1
                border.color: (clockBtn.hovered || GlobalStates.calendarPopupOpen) ? ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25) : "transparent"
                visible: clockBtn.hovered || GlobalStates.calendarPopupOpen

                Rectangle {
                    visible: Effects.bevel
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                    height: 1
                    radius: HudTokens.radiusMedium
                    color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12)
                }
                Rectangle {
                    visible: Effects.bevel
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
                    height: 1
                    radius: HudTokens.radiusMedium
                    color: ColorUtils.applyAlpha(HudTokens.colBlack, HudTokens.alpha40)
                }
            }

            transform: [
                Scale {
                    origin.x: 21
                    origin.y: 32
                    xScale: (!Effects.animationsDisabled && clockBtn.down) ? 0.94 : ((clockBtn.hovered && !Effects.animationsDisabled) ? 1.05 : 1.0)
                    yScale: (!Effects.animationsDisabled && clockBtn.down) ? 0.94 : ((clockBtn.hovered && !Effects.animationsDisabled) ? 1.05 : 1.0)
                    Behavior on xScale { NumberAnimation { duration: (!Effects.animationsDisabled && clockBtn.down) ? 50 : 80; easing.type: Easing.OutCubic } }
                    Behavior on yScale { NumberAnimation { duration: (!Effects.animationsDisabled && clockBtn.down) ? 50 : 80; easing.type: Easing.OutCubic } }
                },
                Translate {
                    y: (clockBtn.hovered && !Effects.animationsDisabled && !clockBtn.down) ? -1 : 0
                    Behavior on y { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
                }
            ]

            contentItem: Column {
                anchors.centerIn: parent
                spacing: 0

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.pixelSize: Typo.time.pixelSize
                    font.features: { "tnum": 1 }
                    font.family: Typo.time.fontFamily
                    font.weight: Font.DemiBold
                    color: HudTokens.colTextHigh
                    text: {
                        var parts = DateTime.time.split(/[: ]/);
                        return (parts[0] ?? "12").padStart(2, "0");
                    }
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.pixelSize: Typo.time.pixelSize
                    font.features: { "tnum": 1 }
                    font.family: Typo.time.fontFamily
                    font.weight: Font.Medium
                    color: HudTokens.colCyan
                    text: {
                        var parts = DateTime.time.split(/[: ]/);
                        return (parts[1] ?? "00").padStart(2, "0");
                    }
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.pixelSize: Typo.label.pixelSize
                    font.features: { "tnum": 1 }
                    font.family: Appearance.font.family.monospace
                    color: HudTokens.colMuted
                    text: Qt.formatDate(DateTime.clock.date, "ddd").toUpperCase()
                }
            }



            Bar.StyledPopup {
                hoverTarget: clockBtn
                StyledText {
                    color: HudTokens.colWhite
                    text: DateTime.time + "\n" + DateTime.shortDate + "\nClick for Calendar"
                }
            }
        }

        VerticalMedia {
            id: mediaWidget
            Layout.alignment: Qt.AlignHCenter
            visible: MprisController.activePlayer !== null
        }

        DockButton {
            id: notifBtn
            toggled: GlobalStates.notificationPopupOpen
            glowColor: Notifications.silent ? "transparent" : (Notifications.unread > 0 ? HudTokens.colCyan : HudTokens.colViolet)
            plateTintColor: Notifications.unread > 0
                ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18)
                : (notifBtn.toggled ? ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18) : "transparent")

            contentItem: Item {
                width: 24
                height: 24
                anchors.centerIn: parent

                Icon {
                    anchors.centerIn: parent
                    text: "notifications"
                    fadeDuration: 140
                }

                Rectangle {
                    id: dndSlash
                    visible: Notifications.silent
                    anchors.centerIn: parent
                    width: 18
                    height: 1.5
                    rotation: -45
                    color: HudTokens.colViolet
                }

                Rectangle {
                    id: unreadBadgeDot
                    anchors {
                        top: parent.top
                        right: parent.right
                        topMargin: 2
                        rightMargin: 2
                    }
                    implicitWidth: 6
                    implicitHeight: 6
                    radius: HudTokens.radiusTiny
                    color: HudTokens.colCyan
                    visible: scale > 0.01 && !Notifications.silent
                    scale: (Notifications.unread > 0 && !Notifications.silent) ? 1.0 : 0.0

                    Behavior on scale {
                        NumberAnimation {
                            duration: (unreadBadgeDot.scale > 0.5) ? Effects.duration(180) : Effects.duration(120)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: (unreadBadgeDot.scale > 0.5) ? Motion.springCurve : Motion.standardCurve
                        }
                    }
                }
            }

            onClicked: GlobalStates.notificationPopupOpen = !GlobalStates.notificationPopupOpen
            altAction: () => {
                Notifications.silent = !Notifications.silent;
            }

            Bar.StyledPopup {
                hoverTarget: notifBtn
                StyledText {
                    color: HudTokens.colWhite
                    text: "Notifications (" + Notifications.unread + ")
Left-click: Notifications | Right-click: DND"
                }
            }
        }

        DockButton {
            id: powerBtn
            glowColor: HudTokens.colPink
            plateTintColor: GlobalStates.sessionOpen ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18) : "transparent"
            toggled: GlobalStates.sessionOpen
            colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25)
            colRipple: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha40)

            contentItem: Icon {
                anchors.centerIn: parent
                text: "power_settings_new"
                fadeDuration: 140
            }

            onClicked: GlobalStates.sessionOpen = !GlobalStates.sessionOpen

            Bar.StyledPopup {
                hoverTarget: powerBtn
                StyledText {
                    color: HudTokens.colWhite
                    text: "Power / Session Menu"
                }
            }
        }

        DockButton {
            id: ccBtn
            glowColor: HudTokens.colViolet
            plateTintColor: GlobalStates.sidebarRightOpen ? ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18) : "transparent"
            colBackgroundToggled: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)
            toggled: GlobalStates.sidebarRightOpen

            contentItem: Icon {
                anchors.centerIn: parent
                text: "tune"
                fadeDuration: 140
            }

            onClicked: GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen

            Bar.StyledPopup {
                hoverTarget: ccBtn
                StyledText {
                    color: HudTokens.colWhite
                    text: "Control Center (All Controls)"
                }
            }
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8
            Layout.bottomMargin: 8
            implicitWidth: 32
            implicitHeight: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: HudTokens.colSurfaceHigh }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Item {
            Layout.fillHeight: true
        }


        Bar.SysTray {
            Layout.alignment: Qt.AlignHCenter
            vertical: true
            Layout.fillWidth: true
            Layout.fillHeight: false
            invertSide: true
        }

        DockButton {
            id: netBtn
            glowColor: Network.wifiEnabled ? ((Network.wifiStatus === "connected" || Network.active !== null) ? HudTokens.colCyan : HudTokens.colNeutral) : HudTokens.colPink
            toggled: GlobalStates.wifiPopupOpen

            plateTintColor: {
                if (!Network.wifiEnabled || Network.wifiStatus === "disabled")
                    return ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18);
                if (Network.wifiConnecting || Network.wifiStatus === "connecting")
                    return "transparent";
                if (Network.wifiStatus === "connected" || Network.active !== null) {
                    if ((Network.active?.strength ?? 0) <= 25)
                        return ColorUtils.applyAlpha(HudTokens.colNeutral, HudTokens.alpha40);
                    return ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18);
                }
                return "transparent";
            }

            SequentialAnimation {
                id: wifiConnectingPulseAnim
                NumberAnimation {
                    target: netBtn
                    property: "scale"
                    from: 1.0
                    to: 1.08
                    duration: 70
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: netBtn
                    property: "scale"
                    from: 1.08
                    to: 1.0
                    duration: 70
                    easing.type: Easing.OutCubic
                }
            }

            Connections {
                target: Network
                function onWifiConnectingChanged() {
                    if ((Network.wifiConnecting || Network.wifiStatus === "connecting") && !Effects.animationsDisabled) {
                        wifiConnectingPulseAnim.restart();
                    }
                }
            }

            contentItem: Item {
                width: 24
                height: 24
                anchors.centerIn: parent

                Icon {
                    anchors.centerIn: parent
                    text: "signal_wifi_off"
                    visible: opacity > 0.01
                    opacity: (!Network.wifiEnabled || Network.wifiStatus === "disabled") ? 1.0 : 0.0
                    fadeDuration: 140
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Effects.duration(140)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.curveStandard
                        }
                    }
                }

                Shape {
                    id: wifiShape
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    visible: opacity > 0.01
                    opacity: (Network.wifiEnabled && Network.wifiStatus !== "disabled") ? 1.0 : 0.0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Effects.duration(140)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.curveStandard
                        }
                    }

                    readonly property int strength: Network.active?.strength ?? 0
                    readonly property bool isConnected: Network.wifiStatus === "connected" || Network.active !== null

                    ShapePath {
                        strokeWidth: 2
                        strokeColor: HudTokens.colNeutral
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: 12
                            centerY: 18
                            radiusX: 5.5
                            radiusY: 5.5
                            startAngle: -135
                            sweepAngle: 90
                        }
                    }

                    ShapePath {
                        strokeWidth: 2
                        strokeColor: (wifiShape.isConnected && wifiShape.strength <= 25) ? ColorUtils.applyAlpha(HudTokens.colNeutral, HudTokens.alpha25) : HudTokens.colNeutral
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: 12
                            centerY: 18
                            radiusX: 9.5
                            radiusY: 9.5
                            startAngle: -135
                            sweepAngle: 90
                        }
                    }

                    ShapePath {
                        strokeWidth: 2
                        strokeColor: (wifiShape.isConnected && wifiShape.strength <= 60) ? ColorUtils.applyAlpha(HudTokens.colNeutral, HudTokens.alpha25) : HudTokens.colNeutral
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: 12
                            centerY: 18
                            radiusX: 13.5
                            radiusY: 13.5
                            startAngle: -135
                            sweepAngle: 90
                        }
                    }
                }
            }

            onClicked: {
                GlobalStates.wifiPopupOpen = !GlobalStates.wifiPopupOpen;
            }
            altAction: () => {
                Network.toggleWifi();
            }

            Bar.StyledPopup {
                hoverTarget: netBtn
                StyledText {
                    color: HudTokens.colWhite
                    text: (Network.active?.ssid || "Wi-Fi") + "\nLeft-click: Networks | Right-click: Toggle"
                }
            }
        }

        DockButton {
            id: btBtn
            visible: BluetoothStatus.available
            glowColor: BluetoothStatus.connected ? HudTokens.colCyan : (BluetoothStatus.enabled ? HudTokens.colViolet : HudTokens.colMuted)
            plateTintColor: BluetoothStatus.connected
                ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18)
                : (!BluetoothStatus.enabled
                    ? ColorUtils.applyAlpha(HudTokens.colMuted, HudTokens.alpha12)
                    : (btBtn.toggled ? ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18) : "transparent"))
            toggled: GlobalStates.bluetoothPopupOpen

            SequentialAnimation {
                id: btConnectedPulseAnim
                NumberAnimation {
                    target: btBtn
                    property: "scale"
                    from: 1.0
                    to: 1.08
                    duration: 70
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: btBtn
                    property: "scale"
                    from: 1.08
                    to: 1.0
                    duration: 70
                    easing.type: Easing.OutCubic
                }
            }

            Connections {
                target: BluetoothStatus
                function onConnectedChanged() {
                    if (BluetoothStatus.connected && !Effects.animationsDisabled) {
                        btConnectedPulseAnim.restart();
                    }
                }
            }

            contentItem: Icon {
                anchors.centerIn: parent
                text: BluetoothStatus.connected
                    ? "bluetooth_connected"
                    : (BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled")
                disabled: !BluetoothStatus.enabled
                fadeDuration: 140
            }

            onClicked: {
                GlobalStates.bluetoothPopupOpen = !GlobalStates.bluetoothPopupOpen;
            }
            altAction: () => {
                if (Bluetooth.defaultAdapter) {
                    Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled;
                }
            }

            Bar.StyledPopup {
                hoverTarget: btBtn
                StyledText {
                    color: HudTokens.colWhite
                    text: (BluetoothStatus.connected ? "Bluetooth: Connected" : (BluetoothStatus.enabled ? "Bluetooth: On" : "Bluetooth: Off"))
                        + "\nLeft-click: Devices | Right-click: Toggle"
                }
            }
        }

        DockButton {
            id: volBtn
            glowColor: Audio.sink?.audio?.muted ? HudTokens.colPink : HudTokens.colCyan
            plateTintColor: Audio.sink?.audio?.muted
                ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18)
                : (volBtn.toggled ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18) : "transparent")
            toggled: GlobalStates.volumePopupOpen

            contentItem: Icon {
                anchors.centerIn: parent
                text: Audio.sink?.audio?.muted
                    ? "volume_off"
                    : ((Audio.sink?.audio?.volume ?? 0) > 0.5 ? "volume_up" : ((Audio.sink?.audio?.volume ?? 0) > 0 ? "volume_down" : "volume_mute"))
                fadeDuration: 120
            }

            onClicked: {
                GlobalStates.volumePopupOpen = !GlobalStates.volumePopupOpen;
            }
            altAction: () => {
                Audio.toggleMute();
            }

            WheelHandler {
                onWheel: event => {
                    if (event.angleDelta.y > 0) Audio.incrementVolume();
                    else Audio.decrementVolume();
                }
            }

            Bar.StyledPopup {
                hoverTarget: volBtn
                StyledText {
                    color: HudTokens.colWhite
                    text: (Audio.sink?.audio?.muted
                        ? "Volume: Muted"
                        : "Volume: " + Math.round((Audio.sink?.audio?.volume ?? 0) * 100) + "%")
                        + "\nLeft-click: Volume Sliders | Right-click: Mute | Scroll: Adjust"
                }
            }
        }

        DockButton {
            id: resBtn
            glowColor: (ResourceUsage.cpuUsage > 0.8 || ResourceUsage.memoryUsedPercentage > 0.85) ? HudTokens.colPink : HudTokens.colBlue
            plateTintColor: resBtn.toggled ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18) : "transparent"
            toggled: GlobalStates.resourcePopupOpen

            contentItem: Icon {
                anchors.centerIn: parent
                text: "developer_board"
                fadeDuration: 120
            }

            onClicked: {
                GlobalStates.resourcePopupOpen = !GlobalStates.resourcePopupOpen;
            }

            altAction: () => {
                Quickshell.execDetached([(Quickshell.env("HOME") || "") + "/.local/bin/free-system-resources", "--all"]);
            }

            Bar.StyledPopup {
                hoverTarget: resBtn
                StyledText {
                    color: HudTokens.colWhite
                    text: "System Resources\n"
                        + "CPU: " + Math.round(ResourceUsage.cpuUsage * 100) + "%\n"
                        + "RAM: " + Math.round(ResourceUsage.memoryUsedPercentage * 100) + "% (" + (ResourceUsage.memoryUsed / 1048576).toFixed(1) + " GB)\n"
                        + "GPU: " + Math.round(ResourceUsage.gpuUsage * 100) + "% (" + ResourceUsage.gpuStatus + ")\n"
                        + "Left-click: Resource Manager | Right-click: Quick Boost"
                }
            }
        }

        BatteryIndicator {
            Layout.alignment: Qt.AlignHCenter
            visible: Battery.available
        }
    }
}
