// Wi-Fi settings and network selection popup
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs
import qs.services
import qs.services.network
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

RailPanel {
    id: root
    property string activePasswordSsid: ""
    visible: GlobalStates.wifiPopupOpen

    function hide() {
        root.activePasswordSsid = "";
        GlobalStates.wifiPopupOpen = false;
    }

    atEnd: true
    naturalWidth: 386
    naturalHeight: mainContainer.implicitHeight
    WlrLayershell.namespace: "quickshell:wifiPopup"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"


    onVisibleChanged: {
        if (visible) {
            Network.rescanWifi(false);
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

    Connections {
        target: Network
        function onWifiEnabledChanged() {
            if (root.visible && Network.wifiEnabled) Network.rescanWifi(false);
        }
        function onWifiConnectingChanged() {
            if (Network.wifiConnecting) {
                root.activePasswordSsid = "";
            }
        }
        function onLastConnectionErrorChanged() {
            if (Network.lastConnectionError.length > 0 && Network.connectingSsid.length > 0) {
                root.activePasswordSsid = Network.connectingSsid;
            }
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
        target: "wifiPopup"
        function toggle(): void {
            GlobalStates.wifiPopupOpen = !GlobalStates.wifiPopupOpen;
        }
        function open(): void {
            GlobalStates.wifiPopupOpen = true;
        }
        function close(): void {
            GlobalStates.wifiPopupOpen = false;
        }
    }

    Item {
        id: popupContent
        width: 380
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

        implicitHeight: columnContent.implicitHeight + 28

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
                spacing: 10

                MaterialSymbol {
                    text: Network.materialSymbol
                    iconSize: 22
                    color: HudTokens.colCyan
                }

                StyledText {
                    text: Translation.tr("Wi-Fi Networks")
                    font.family: Typo.header.fontFamily
                    font.pixelSize: Typo.header.pixelSize
                    font.weight: Typo.header.weight
                    color: HudTokens.colTextHigh
                    Layout.fillWidth: true
                }

                MouseArea {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    enabled: Network.wifiEnabled && !Network.wifiScanning && !Network.wifiConnecting
                    opacity: enabled || Network.wifiScanning ? 1 : .45
                    Accessible.role: Accessible.Button
                    Accessible.name: Translation.tr("Refresh networks")
                    Accessible.onPressAction: Network.rescanWifi()
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Network.rescanWifi()

                    Rectangle {
                        anchors.fill: parent
                        radius: HudTokens.radiusSmall
                        color: parent.containsMouse ? ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40) : "transparent"
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "refresh"
                            iconSize: 18
                            color: Network.wifiScanning ? HudTokens.colCyan : HudTokens.colNeutral
                        }
                    }
                }

                MouseArea {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 36
                    Accessible.role: Accessible.CheckBox
                    Accessible.name: "Wi-Fi"
                    Accessible.checked: Network.wifiEnabled
                    Accessible.onPressAction: Network.toggleWifi()
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Network.toggleWifi()

                    Rectangle {
                        anchors.centerIn: parent
                        width: 44; height: 24; radius: 12
                        color: Network.wifiEnabled ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40)
                        Behavior on color { ColorAnimation { duration: Motion.fast } }

                        Rectangle {
                            width: 18
                            height: 18
                            radius: 9
                            anchors.verticalCenter: parent.verticalCenter
                            x: Network.wifiEnabled ? 23 : 3
                            color: Network.wifiEnabled ? HudTokens.colBackground : HudTokens.colWhite
                            Behavior on x { NumberAnimation { duration: Motion.fast; easing.type: Easing.OutQuad } }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: protonCol.implicitHeight + 16
                radius: HudTokens.radiusSmall
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha40)
                border.width: 1
                border.color: Network.protonActive ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40) : ColorUtils.applyAlpha(HudTokens.colMuted, HudTokens.alpha18)
                Behavior on implicitHeight {
                    NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart }
                }

                ColumnLayout {
                    id: protonCol
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        MaterialSymbol {
                            text: "shield"
                            iconSize: 16
                            color: Network.protonActive ? HudTokens.colCyan : HudTokens.colDim
                        }

                        StyledText {
                            text: Translation.tr("Proton VPN")
                            font.pixelSize: Typo.value.pixelSize
                            font.weight: Font.Bold
                            color: HudTokens.colText
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            width: 8
                            height: 8
                            radius: HudTokens.radiusTiny
                            color: Network.protonActive ? HudTokens.colCyan : HudTokens.colMuted
                        }

                        StyledText {
                            text: Network.protonActive ? Translation.tr("Active") : Translation.tr("Inactive")
                            font.pixelSize: Typo.label.pixelSize
                            font.weight: Font.DemiBold
                            color: Network.protonActive ? HudTokens.colCyan : HudTokens.colDim
                        }

                        Rectangle {
                            id: vpnToggleBtn
                            implicitWidth: 54
                            implicitHeight: 24
                            radius: HudTokens.radiusMedium
                            color: Network.protonActive ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18) : ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
                            border.width: 1
                            border.color: Network.protonActive ? HudTokens.colCyan : (vpnToggleMouse.containsMouse ? HudTokens.colMuted : HudTokens.colSurfaceHigh)

                            Behavior on color { ColorAnimation { duration: Effects.duration(140) } }
                            Behavior on border.color { ColorAnimation { duration: Effects.duration(140) } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 4

                                MaterialSymbol {
                                    text: Network.protonBusy ? "sync" : (Network.protonActive ? "check" : "power_settings_new")
                                    iconSize: 13
                                    color: Network.protonActive ? HudTokens.colCyan : (vpnToggleMouse.containsMouse ? HudTokens.colText : HudTokens.colMuted)
                                    RotationAnimation on rotation {
                                        running: root.visible && Network.protonBusy && !Effects.animationsDisabled
                                        loops: Animation.Infinite
                                        from: 0
                                        to: 360
                                        duration: 350
                                    }
                                }

                                StyledText {
                                    text: Network.protonBusy ? "..." : (Network.protonActive ? "ON" : "OFF")
                                    font.pixelSize: Typo.caption.pixelSize
                                    font.weight: Font.Bold
                                    font.family: Typo.mono.fontFamily
                                    font.features: { "tnum": 1 }
                                    color: Network.protonActive ? HudTokens.colCyan : (vpnToggleMouse.containsMouse ? HudTokens.colText : HudTokens.colMuted)
                                }
                            }

                            MouseArea {
                                id: vpnToggleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Network.toggleProton();
                                }
                            }
                        }
                    }

                    RowLayout {
                        visible: Network.protonActive
                        Layout.fillWidth: true
                        spacing: 12

                        StyledText {
                            text: Network.protonIp.length > 0 ? `Tunnel IP: ${Network.protonIp}` : "Interface: proton (Encrypted)"
                            font.pixelSize: Typo.label.pixelSize
                            font.family: Typo.label.fontFamily
                            font.features: { "tnum": 1 }
                            color: HudTokens.colDim
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }

                        StyledText {
                            text: "KillSwitch Active"
                            font.pixelSize: Typo.label.pixelSize
                            color: HudTokens.colCyan
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            Rectangle {
                id: progressTrack
                Layout.fillWidth: true
                height: 2
                visible: Network.wifiScanning
                color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40)
                clip: true

                Rectangle {
                    width: progressTrack.width * 0.4
                    height: progressTrack.height
                    color: HudTokens.colCyan
                    SequentialAnimation on x {
                        running: root.visible && Network.wifiScanning && !Effects.animationsDisabled
                        loops: Animation.Infinite
                        NumberAnimation { from: -progressTrack.width * 0.4; to: progressTrack.width; duration: 1000 }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: HudTokens.radiusSmall
                visible: Network.wifiConnecting
                color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)
                border.width: 1
                border.color: HudTokens.colCyan

                SequentialAnimation on opacity {
                    running: root.visible && Network.wifiConnecting && !Effects.animationsDisabled
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.6; to: 1.0; duration: 100; easing.type: Easing.OutQuad }
                    NumberAnimation { from: 1.0; to: 0.6; duration: 100; easing.type: Easing.OutQuad }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    MaterialSymbol {
                        text: "progress_activity"
                        iconSize: 18
                        color: HudTokens.colCyan

                        RotationAnimator on rotation {
                            running: root.visible && Network.wifiConnecting && !Effects.animationsDisabled
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: 320
                        }
                    }

                    StyledText {
                        text: (Network.wifiConnectTarget?.ssid ? Translation.tr("Connecting to %1...").arg(Network.wifiConnectTarget.ssid) : Translation.tr("Connecting to Wi-Fi..."))
                        font.family: Typo.value.fontFamily
                        font.pixelSize: Typo.value.pixelSize
                        font.weight: Typo.value.weight
                        color: HudTokens.colTextHigh
                        Layout.fillWidth: true
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 60
                radius: HudTokens.radiusMedium
                visible: !Network.wifiEnabled
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha40)
                border.width: 1
                border.color: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    MaterialSymbol {
                        text: "wifi_off"
                        iconSize: 24
                        color: HudTokens.colPink
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            text: Translation.tr("Wi-Fi is disabled")
                            font.family: Typo.value.fontFamily
                            font.weight: Font.Bold
                            font.pixelSize: Typo.value.pixelSize
                            color: HudTokens.colTextHigh
                        }
                        StyledText {
                            text: Translation.tr("Enable to discover networks")
                            font.family: Typo.label.fontFamily
                            font.pixelSize: Typo.label.pixelSize
                            color: HudTokens.colNeutral
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: currentNetCol.implicitHeight + 16
                radius: HudTokens.radiusMedium
                visible: Network.wifiEnabled && Network.active !== null
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
                border.width: 1
                border.color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40)

                ColumnLayout {
                    id: currentNetCol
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
                            text: "check_circle"
                            iconSize: 18
                            color: HudTokens.colCyan
                        }

                        StyledText {
                            text: Network.active?.ssid ?? Translation.tr("Connected")
                            font.family: Typo.title.fontFamily
                            font.pixelSize: Typo.title.pixelSize
                            font.weight: Typo.title.weight
                            color: HudTokens.colWhite
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        StyledText {
                            text: `${Network.active?.strength ?? 0}%`
                            font.family: Typo.mono.fontFamily
                            font.pixelSize: Typo.label.pixelSize
                            font.features: Typo.mono.features
                            horizontalAlignment: Text.AlignRight
                            color: HudTokens.colCyan
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        StyledText {
                            visible: Network.currentIp.length > 0
                            text: Network.currentIp
                            font.family: Typo.mono.fontFamily
                            font.pixelSize: Typo.label.pixelSize
                            font.features: Typo.mono.features
                            color: HudTokens.colNeutral
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }

                        StyledText {
                            visible: Network.currentRate.length > 0
                            text: Network.currentRate
                            font.family: Typo.mono.fontFamily
                            font.pixelSize: Typo.label.pixelSize
                            font.features: Typo.mono.features
                            color: HudTokens.colNeutral
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }

                        StyledText {
                            text: Network.active?.isSecure ? (Network.active?.security || "Secured") : "Open"
                            font.family: Typo.mono.fontFamily
                            font.pixelSize: Typo.label.pixelSize
                            font.features: Typo.mono.features
                            color: HudTokens.colNeutral
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        MouseArea {
                            Layout.fillWidth: true
                            implicitHeight: 26
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Network.reconnectWifiNetwork()

                            Rectangle {
                                anchors.fill: parent
                                radius: HudTokens.radiusSmall
                                color: parent.containsMouse ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25) : ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40)
                                border.width: 1
                                border.color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 4
                                    anchors.rightMargin: 4
                                    spacing: 4
                                    MaterialSymbol {
                                        text: "refresh"
                                        iconSize: 14
                                        color: HudTokens.colCyan
                                    }
                                    StyledText {
                                        text: Translation.tr("Reconnect")
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignHCenter
                                        font.family: Typo.label.fontFamily
                                        font.pixelSize: Typo.label.pixelSize
                                        font.weight: Font.DemiBold
                                        color: HudTokens.colCyan
                                    }
                                }
                            }
                        }

                        MouseArea {
                            Layout.fillWidth: true
                            implicitHeight: 26
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Network.disconnectWifiNetwork()

                            Rectangle {
                                anchors.fill: parent
                                radius: HudTokens.radiusSmall
                                color: parent.containsMouse ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25) : ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40)
                                border.width: 1
                                border.color: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha40)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 4
                                    anchors.rightMargin: 4
                                    spacing: 4
                                    MaterialSymbol {
                                        text: "link_off"
                                        iconSize: 14
                                        color: HudTokens.colPink
                                    }
                                    StyledText {
                                        text: Translation.tr("Disconnect")
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignHCenter
                                        font.family: Typo.label.fontFamily
                                        font.pixelSize: Typo.label.pixelSize
                                        font.weight: Font.DemiBold
                                        color: HudTokens.colPink
                                    }
                                }
                            }
                        }

                        MouseArea {
                            Layout.fillWidth: true
                            implicitHeight: 26
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (Network.active?.ssid) {
                                    Network.forgetWifiNetwork(Network.active.ssid);
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: HudTokens.radiusSmall
                                color: parent.containsMouse ? ColorUtils.applyAlpha(HudTokens.colMuted, HudTokens.alpha40) : ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40)
                                border.width: 1
                                border.color: ColorUtils.applyAlpha(HudTokens.colMuted, HudTokens.alpha25)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 4
                                    anchors.rightMargin: 4
                                    spacing: 4
                                    MaterialSymbol {
                                        text: "delete"
                                        iconSize: 14
                                        color: HudTokens.colNeutral
                                    }
                                    StyledText {
                                        text: Translation.tr("Forget")
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignHCenter
                                        font.family: Typo.label.fontFamily
                                        font.pixelSize: Typo.label.pixelSize
                                        color: HudTokens.colNeutral
                                    }
                                }
                            }
                        }
                    }
                }
            }

            StyledText {
                visible: Network.wifiEnabled
                text: Translation.tr("Available Networks")
                font.family: Typo.label.fontFamily
                font.pixelSize: Typo.label.pixelSize
                font.weight: Font.DemiBold
                color: HudTokens.colDim
            }


            // Active networks list and state delegates
            ListView {
                id: netList
                Layout.fillWidth: true
                implicitHeight: Math.min(260, count * 44)
                clip: true
                spacing: 4
                visible: Network.wifiEnabled

                model: ScriptModel {
                    values: Network.friendlyWifiNetworks.filter(n => !n.active)
                }

                delegate: Rectangle {
                    id: delegateItem
                    required property WifiAccessPoint modelData
                    readonly property bool isSaved: Network.isSaved(delegateItem.modelData?.ssid ?? "")
                    readonly property bool isPasswordOpen: root.activePasswordSsid.length > 0 && root.activePasswordSsid === (delegateItem.modelData?.ssid ?? "") && (delegateItem.modelData?.isSecure ?? false)
                    readonly property bool isWrongPass: isPasswordOpen && (Network.lastConnectionError.length > 0)
                    readonly property bool isConnecting: Network.wifiConnecting && (Network.connectingSsid === (delegateItem.modelData?.ssid ?? "") || Network.wifiConnectTarget?.ssid === (delegateItem.modelData?.ssid ?? ""))

                    width: netList.width
                    implicitHeight: isPasswordOpen ? delegateCol.implicitHeight + 12 : 38
                    Behavior on implicitHeight { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }

                    radius: HudTokens.radiusSmall
                    color: isWrongPass
                        ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha12)
                        : (itemArea.containsMouse ? ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60) : ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha40))
                    border.width: 1
                    border.color: isWrongPass ? HudTokens.colPink : (isPasswordOpen ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colMuted, HudTokens.alpha18))

                    Rectangle {
                        anchors.fill: parent
                        radius: HudTokens.radiusSmall
                        visible: delegateItem.isConnecting
                        color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)
                        border.width: 1
                        border.color: HudTokens.colCyan
                        SequentialAnimation on opacity {
                            running: root.visible && delegateItem.isConnecting && !Effects.animationsDisabled
                            loops: Animation.Infinite
                            NumberAnimation { from: 0.4; to: 1.0; duration: 100; easing.type: Easing.OutQuad }
                            NumberAnimation { from: 1.0; to: 0.4; duration: 100; easing.type: Easing.OutQuad }
                        }
                    }

                    ColumnLayout {
                        id: delegateCol
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 4

                        MouseArea {
                            id: itemArea
                            Layout.fillWidth: true
                            Layout.fillHeight: !delegateItem.isPasswordOpen
                            implicitHeight: 26
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (delegateItem.isSaved) {
                                    root.activePasswordSsid = "";
                                    Network.connectToWifiNetwork(delegateItem.modelData);
                                } else if (delegateItem.modelData?.isSecure) {
                                    if (root.activePasswordSsid === delegateItem.modelData.ssid) {
                                        root.activePasswordSsid = "";
                                    } else {
                                        root.activePasswordSsid = delegateItem.modelData.ssid;
                                        Network.lastConnectionError = "";
                                    }
                                } else if (delegateItem.modelData) {
                                    root.activePasswordSsid = "";
                                    Network.connectToWifiNetwork(delegateItem.modelData);
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                spacing: 8

                                Item {
                                    implicitWidth: 16
                                    implicitHeight: 16

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 2
                                        visible: delegateItem.isConnecting

                                        Repeater {
                                            model: 4
                                            Rectangle {
                                                width: 2
                                                height: 4 + index * 3
                                                radius: HudTokens.radiusHairline
                                                color: HudTokens.colCyan
                                                opacity: 0.35

                                                SequentialAnimation on opacity {
                                                    loops: Animation.Infinite
                                                    running: root.visible && delegateItem.isConnecting && !Effects.animationsDisabled
                                                    PauseAnimation { duration: index * 20 }
                                                    NumberAnimation { from: 0.35; to: 1.0; duration: 200 }
                                                    NumberAnimation { from: 1.0; to: 0.35; duration: 200 }
                                                    PauseAnimation { duration: (3 - index) * 20 }
                                                }
                                            }
                                        }
                                    }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        visible: !delegateItem.isConnecting
                                        text: {
                                            const s = delegateItem.modelData?.strength ?? 0;
                                            return s > 80 ? "signal_wifi_4_bar" : s > 60 ? "network_wifi_3_bar" : s > 40 ? "network_wifi_2_bar" : "network_wifi_1_bar";
                                        }
                                        iconSize: 16
                                        color: (delegateItem.modelData?.strength ?? 0) > 50 ? HudTokens.colCyan : HudTokens.colNeutral
                                    }
                                }

                                StyledText {
                                    text: delegateItem.modelData?.ssid || Translation.tr("Hidden Network")
                                    font.family: Typo.value.fontFamily
                                    font.pixelSize: Typo.value.pixelSize
                                    color: HudTokens.colText
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    visible: delegateItem.isSaved && !delegateItem.isConnecting
                                    implicitWidth: savedLabel.implicitWidth + 16
                                    implicitHeight: 18
                                    radius: HudTokens.radiusTiny
                                    color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)
                                    border.width: 1
                                    border.color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
                                    StyledText {
                                        id: savedLabel
                                        anchors.centerIn: parent
                                        text: Translation.tr("Saved")
                                        font.family: Typo.caption.fontFamily
                                        font.pixelSize: Typo.caption.pixelSize
                                        font.weight: Font.DemiBold
                                        color: HudTokens.colCyan
                                    }
                                }

                                MouseArea {
                                    visible: delegateItem.isSaved && !delegateItem.isConnecting && itemArea.containsMouse
                                    implicitWidth: connectLabel.implicitWidth + 20
                                    implicitHeight: 20
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.activePasswordSsid = "";
                                        Network.connectToWifiNetwork(delegateItem.modelData);
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: HudTokens.radiusTiny
                                        color: parent.containsMouse ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
                                        border.width: 1
                                        border.color: HudTokens.colCyan
                                        StyledText {
                                            id: connectLabel
                                            anchors.centerIn: parent
                                            text: Translation.tr("Connect")
                                            font.family: Typo.caption.fontFamily
                                            font.pixelSize: Typo.caption.pixelSize
                                            font.weight: Font.Bold
                                            color: parent.parent.containsMouse ? HudTokens.colBackground : HudTokens.colCyan
                                        }
                                    }
                                }

                                MouseArea {
                                    visible: delegateItem.isSaved && !delegateItem.isConnecting && itemArea.containsMouse
                                    implicitWidth: 20
                                    implicitHeight: 20
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.activePasswordSsid === delegateItem.modelData?.ssid) {
                                            root.activePasswordSsid = "";
                                        } else {
                                            root.activePasswordSsid = delegateItem.modelData?.ssid ?? "";
                                            Network.lastConnectionError = "";
                                        }
                                    }
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "edit"
                                        iconSize: 13
                                        color: parent.containsMouse ? HudTokens.colCyan : HudTokens.colDim
                                    }
                                }

                                MaterialSymbol {
                                    visible: delegateItem.modelData?.isSecure ?? false
                                    text: "lock"
                                    iconSize: 14
                                    color: HudTokens.colMuted
                                }

                                StyledText {
                                    text: `${delegateItem.modelData?.strength ?? 0}%`
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    horizontalAlignment: Text.AlignRight
                                    color: HudTokens.colMuted
                                }
                            }
                        }


                        // Password input and network authentication
                        ColumnLayout {
                            id: passCol
                            visible: delegateItem.isPasswordOpen
                            Layout.fillWidth: true
                            spacing: 4

                            StyledText {
                                visible: passCol.visible && (Network.lastConnectionError.length > 0)
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: Translation.tr("⚠️ Connection failed. Check password.")
                                font.family: Typo.label.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                font.weight: Font.DemiBold
                                color: HudTokens.colPink
                                wrapMode: Text.Wrap
                                elide: Text.ElideRight
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    id: passBox
                                    property bool showPassword: false
                                    Layout.fillWidth: true
                                    implicitHeight: 28
                                    radius: HudTokens.radiusSmall
                                    color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
                                    border.width: 1
                                    border.color: (Network.lastConnectionError.length > 0) ? HudTokens.colPink : HudTokens.colCyan

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 4
                                        spacing: 4

                                        TextInput {
                                            id: passInput
                                            Layout.fillWidth: true
                                            verticalAlignment: TextInput.AlignVCenter
                                            font.family: Typo.mono.fontFamily
                                            font.pixelSize: Typo.value.pixelSize
                                            font.features: Typo.mono.features
                                            color: HudTokens.colWhite
                                            echoMode: passBox.showPassword ? TextInput.Normal : TextInput.Password
                                            inputMethodHints: Qt.ImhSensitiveData
                                            focus: passCol.visible
                                            onAccepted: {
                                                if (delegateItem.modelData) {
                                                    Network.connectToWifiNetwork(delegateItem.modelData, passInput.text);
                                                }
                                            }
                                        }

                                        MouseArea {
                                            width: 22
                                            height: 22
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: passBox.showPassword = !passBox.showPassword

                                             MaterialSymbol {
                                                anchors.centerIn: parent
                                                text: passBox.showPassword ? "visibility_off" : "visibility"
                                                iconSize: 14
                                                color: passBox.showPassword ? HudTokens.colCyan : HudTokens.colDim
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    implicitWidth: joinLabel.implicitWidth + 24
                                    implicitHeight: 28
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (delegateItem.modelData) {
                                            Network.connectToWifiNetwork(delegateItem.modelData, passInput.text);
                                        }
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: HudTokens.radiusSmall
                                        color: parent.containsMouse ? HudTokens.colCyan : HudTokens.colCyan
                                        StyledText {
                                            id: joinLabel
                                            anchors.centerIn: parent
                                            text: delegateItem.isSaved ? Translation.tr("Connect") : Translation.tr("Join")
                                            font.family: Typo.label.fontFamily
                                            font.pixelSize: Typo.label.pixelSize
                                            font.weight: Font.Bold
                                            color: HudTokens.colBackground
                                        }
                                    }
                                }

                                MouseArea {
                                    width: 28
                                    height: 28
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.activePasswordSsid = "";
                                        Network.lastConnectionError = "";
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: HudTokens.radiusSmall
                                        color: parent.containsMouse ? ColorUtils.applyAlpha(HudTokens.colMuted, HudTokens.alpha40) : "transparent"
                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            text: "close"
                                            iconSize: 14
                                            color: HudTokens.colNeutral
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            StyledText {
                visible: Network.wifiEnabled && netList.count === 0 && !Network.wifiScanning
                text: Translation.tr("No other Wi-Fi networks found")
                font.family: Typo.label.fontFamily
                font.pixelSize: Typo.label.pixelSize
                color: HudTokens.colMuted
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                Layout.bottomMargin: 8
            }
        }
    }

        Shape {
            id: popupArrow
            visible: root.dock.dx > 0
            anchors.right: mainContainer.left
            anchors.rightMargin: -1
            rotation: 180
            anchors.bottom: mainContainer.bottom
            anchors.bottomMargin: HudTokens.gapsOut + 1 + 9 + 2.5 * 38 - root.margins.bottom - height / 2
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
