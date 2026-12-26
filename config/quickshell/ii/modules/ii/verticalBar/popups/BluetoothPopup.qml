// Bluetooth device manager popup
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

PanelWindow {
    id: root
    visible: GlobalStates.bluetoothPopupOpen
    property var scanAdapter: null
    property string pendingAddress: ""
    property string pendingLabel: ""
    property string forgetAddress: ""
    property string feedback: ""
    function stopScan() {
        scanTimeout.stop()
        if (scanAdapter) scanAdapter.discovering = false
        scanAdapter = null
    }
    function scan() {
        const adapter = Bluetooth.defaultAdapter
        if (!adapter?.enabled || pendingAddress || scanDelay.running) return
        if (scanAdapter) { stopScan(); return }
        if (adapter.discovering) {
            feedback = "Another Bluetooth client is scanning"
            feedbackTimeout.restart()
            return
        }
        feedback = ""
        scanAdapter = adapter
        adapter.discovering = true
        scanTimeout.restart()
        scanDelay.restart()
    }
    function finish(message) {
        pendingAddress = ""
        pendingLabel = ""
        operationTimeout.stop()
        feedback = message
        feedbackTimeout.restart()
    }
    Timer { id: scanTimeout; interval: 15000; onTriggered: root.stopScan() }
    Timer { id: scanDelay; interval: 500 }
    Timer { id: powerDelay; interval: 900 }
    Timer { id: feedbackTimeout; interval: 5000; onTriggered: root.feedback = "" }
    Timer { id: forgetTimeout; interval: 4000; onTriggered: root.forgetAddress = "" }
    readonly property var pendingDevice: pendingAddress ? Bluetooth.devices.values.find(d => d.address === pendingAddress) : null
    Connections {
        target: root.pendingDevice
        function onStateChanged() {
            if (root.pendingLabel === "Connecting…" && root.pendingDevice?.state === BluetoothDeviceState.Disconnected)
                root.finish("Connection failed · Check the device and retry")
        }
        function onPairingChanged() {
            if (root.pendingLabel === "Pairing…" && !root.pendingDevice?.pairing)
                pairingResult.restart()
        }
    }
    Timer {
        id: pairingResult
        interval: 450
        onTriggered: if (root.pendingLabel === "Pairing…") root.finish(root.pendingDevice?.paired ? "Paired" : "Pairing failed · Check pairing mode")
    }
    Timer {
        id: operationTimeout
        interval: 25000
        onTriggered: root.finish("No response · Check pairing mode and retry")
    }

    function hide() {
        GlobalStates.bluetoothPopupOpen = false;
    }

    exclusiveZone: 0
    implicitWidth: 386
    implicitHeight: Math.min(600, mainContainer.implicitHeight)
    WlrLayershell.namespace: "quickshell:bluetoothPopup"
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
            stopScan()
            forgetAddress = ""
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
        target: "bluetoothPopup"
        function toggle() {
            GlobalStates.bluetoothPopupOpen = !GlobalStates.bluetoothPopupOpen;
        }
        function open() {
            GlobalStates.bluetoothPopupOpen = true;
        }
        function close() {
            GlobalStates.bluetoothPopupOpen = false;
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
                spacing: 10

                MaterialSymbol {
                    text: BluetoothStatus.connected ? "bluetooth_connected" : (BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled")
                    iconSize: 22
                    color: BluetoothStatus.enabled ? HudTokens.colCyan : HudTokens.colDim
                }

                StyledText {
                    text: Translation.tr("Bluetooth")
                    font.family: Typo.header.fontFamily
                    font.pixelSize: Typo.header.pixelSize
                    font.weight: Typo.header.weight
                    color: HudTokens.colTextHigh
                    Layout.fillWidth: true
                }

                MouseArea {
                    id: scanMouse
                    visible: BluetoothStatus.enabled
                    enabled: !root.pendingAddress && !scanDelay.running
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    Accessible.name: root.scanAdapter ? "Stop scan" : Bluetooth.defaultAdapter?.discovering ? "Already scanning" : "Scan for devices"
                    ToolTip.visible: containsMouse
                    ToolTip.text: Accessible.name
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    opacity: enabled ? 1.0 : 0.5
                    Behavior on opacity { NumberAnimation { duration: Effects.duration(150) } }

                    onClicked: {
                        if (Bluetooth.defaultAdapter) {
                            if (!Effects.animationsDisabled) {
                                scanBtnPulse.restart();
                            }
                            root.scan()
                        }
                    }

                    SequentialAnimation {
                        id: scanBtnPulse
                        NumberAnimation { target: scanBtnRect; property: "scale"; to: 1.25; duration: Effects.duration(120); easing.type: Easing.OutQuad }
                        NumberAnimation { target: scanBtnRect; property: "scale"; to: 1.0; duration: Effects.duration(120); easing.type: Easing.InQuad }
                    }

                    Rectangle {
                        id: scanBtnRect
                        anchors.fill: parent
                        radius: HudTokens.radiusSmall
                        color: scanMouse.containsMouse ? ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40) : "transparent"
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: root.scanAdapter ? "stop" : Bluetooth.defaultAdapter?.discovering ? "bluetooth_searching" : "refresh"
                            iconSize: 18
                            color: (Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.discovering) ? HudTokens.colCyan : HudTokens.colNeutral
                        }
                    }
                }

                MouseArea {
                    visible: BluetoothStatus.available
                    enabled: !powerDelay.running && !root.pendingAddress
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 24
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (Bluetooth.defaultAdapter) {
                            root.stopScan()
                            powerDelay.restart()
                            Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled;
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: HudTokens.radiusMedium
                        color: BluetoothStatus.enabled ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40)
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Rectangle {
                            width: 18
                            height: 18
                            radius: HudTokens.radiusSmall
                            anchors.verticalCenter: parent.verticalCenter
                            x: BluetoothStatus.enabled ? 23 : 3
                            color: HudTokens.colWhite
                            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                        }
                    }
                }
            }

            Rectangle {
                id: btProgressTrack
                Layout.fillWidth: true
                height: 2
                visible: BluetoothStatus.enabled
                Layout.preferredHeight: 2
                color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40)
                clip: true

                Rectangle {
                    width: btProgressTrack.width * 0.4
                    visible: !!Bluetooth.defaultAdapter?.discovering
                    height: btProgressTrack.height
                    color: HudTokens.colCyan
                    SequentialAnimation on x {
                        running: root.visible && !Effects.animationsDisabled && !!Bluetooth.defaultAdapter?.discovering
                        loops: Animation.Infinite
                        NumberAnimation { from: -btProgressTrack.width * 0.4; to: btProgressTrack.width; duration: 1200 }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 56
                radius: HudTokens.radiusMedium
                visible: !BluetoothStatus.available
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha40)
                border.width: 1
                border.color: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    MaterialSymbol {
                        text: "bluetooth_disabled"
                        iconSize: 22
                        color: HudTokens.colPink
                    }
                    StyledText {
                        text: Translation.tr("No Bluetooth adapter found")
                        font.family: Typo.label.fontFamily
                        font.pixelSize: Typo.label.pixelSize
                        font.weight: Font.DemiBold
                        color: HudTokens.colTextHigh
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 60
                radius: HudTokens.radiusMedium
                visible: BluetoothStatus.available && !BluetoothStatus.enabled
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha40)
                border.width: 1
                border.color: ColorUtils.applyAlpha(HudTokens.colMuted, HudTokens.alpha25)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    MaterialSymbol {
                        text: "bluetooth_disabled"
                        iconSize: 22
                        color: HudTokens.colDim
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            text: Translation.tr("Bluetooth is turned off")
                            font.family: Typo.value.fontFamily
                            font.pixelSize: Typo.value.pixelSize
                            font.weight: Font.Bold
                            color: HudTokens.colTextHigh
                        }
                        StyledText {
                            text: Translation.tr("Turn on to connect paired devices")
                            font.family: Typo.label.fontFamily
                            font.pixelSize: Typo.label.pixelSize
                            color: HudTokens.colDim
                        }
                    }
                }
            }

            ListView {
                id: deviceList
                Layout.fillWidth: true
                implicitHeight: 284
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                reuseItems: false
                clip: true
                spacing: 6
                visible: BluetoothStatus.enabled

                model: ScriptModel {
                    values: BluetoothStatus.friendlyDeviceList.filter(d => !!d)
                }

                delegate: Rectangle {
                    id: devDelegate
                    required property BluetoothDevice modelData
                    readonly property bool isConnected: devDelegate.modelData ? devDelegate.modelData.connected : false
                    readonly property bool isPaired: devDelegate.modelData ? devDelegate.modelData.paired : false
                    readonly property string address: modelData?.address ?? ""
                    readonly property bool pending: !!address && root.pendingAddress === address
                    readonly property bool busy: pending || !!modelData?.pairing || modelData?.state === BluetoothDeviceState.Connecting || modelData?.state === BluetoothDeviceState.Disconnecting
                    readonly property bool bleCompanion: /SpaceBuds.*\bBLE$/i.test(modelData?.name ?? "")
                    readonly property real devBattery: (devDelegate.modelData && devDelegate.modelData.battery !== undefined) ? devDelegate.modelData.battery : 0
                    readonly property bool hasBattery: (devDelegate.modelData && devDelegate.modelData.batteryAvailable) || (devBattery > 0)

                    width: deviceList.width
                    implicitHeight: 52
                    radius: HudTokens.radiusMedium
                    color: devMouse.containsMouse ? ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60) : ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha40)
                    border.width: 1
                    border.color: devDelegate.isConnected ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)

                    Connections {
                        target: devDelegate.modelData
                        function onConnectedChanged() {
                            if (devDelegate.pending && root.pendingLabel !== "Pairing…") root.finish(devDelegate.isConnected ? "Connected" : "Disconnected")
                            if (devDelegate.isConnected && !Effects.animationsDisabled) {
                                connectGlowAnim.restart();
                            }
                        }
                    }

                    SequentialAnimation {
                        id: connectGlowAnim
                        NumberAnimation { target: connectGlowRect; property: "opacity"; from: 0.8; to: 0.0; duration: Effects.duration(240); easing.type: Easing.OutQuad }
                    }

                    Rectangle {
                        id: connectGlowRect
                        anchors.fill: parent
                        radius: HudTokens.radiusMedium
                        color: "transparent"
                        border.width: 2
                        border.color: HudTokens.colCyan
                        opacity: 0.0
                        z: 2
                    }

                    MouseArea {
                        id: devMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }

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

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Item {
                            implicitWidth: 20
                            implicitHeight: 20

                            MaterialSymbol {
                                id: btDevIcon
                                anchors.centerIn: parent
                                text: Icons.getBluetoothDeviceMaterialSymbol(devDelegate.modelData ? (devDelegate.modelData.icon || "") : "")
                                iconSize: 20
                                color: devDelegate.isConnected ? HudTokens.colCyan : HudTokens.colNeutral
                            }

                            Connections {
                                target: devDelegate.modelData
                                function onPairedChanged() {
                                    if (devDelegate.pending && devDelegate.isPaired) root.finish("Paired · Select Connect to use it")
                                    if (devDelegate.isPaired && !Effects.animationsDisabled) {
                                        pairPulse.restart();
                                    }
                                }
                            }

                            SequentialAnimation {
                                id: pairPulse
                                NumberAnimation { target: btDevIcon; property: "scale"; to: 1.30; duration: Effects.duration(100); easing.type: Easing.OutQuad }
                                NumberAnimation { target: btDevIcon; property: "scale"; to: 1.0; duration: Effects.duration(100); easing.type: Easing.InQuad }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            StyledText {
                                text: devDelegate.modelData?.name || devDelegate.address || Translation.tr("Unknown device")
                                textFormat: Text.PlainText
                                font.family: Typo.value.fontFamily
                                font.pixelSize: Typo.value.pixelSize
                                font.weight: devDelegate.isConnected ? Font.Bold : Font.Normal
                                color: HudTokens.colText
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            RowLayout {
                                spacing: 6
                                StyledText {
                                    text: devDelegate.pending ? root.pendingLabel : devDelegate.busy ? "Working…" : devDelegate.bleCompanion ? "BLE · no audio profile" : devDelegate.isConnected ? "Connected" : devDelegate.isPaired ? "Paired" : "Available"
                                    font.family: Typo.label.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    color: devDelegate.isConnected ? HudTokens.colCyan : HudTokens.colMuted
                                }

                                RowLayout {
                                    visible: devDelegate.hasBattery
                                    spacing: 4
                                    Layout.alignment: Qt.AlignVCenter

                                    Rectangle {
                                        implicitWidth: 32
                                        implicitHeight: 4
                                        radius: HudTokens.radiusHairline
                                        color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60)
                                        clip: true

                                        Rectangle {
                                            width: parent.width * Math.min(1.0, Math.max(0.0, devDelegate.devBattery))
                                            height: parent.height
                                            radius: HudTokens.radiusHairline
                                            color: HudTokens.colCyan
                                        }
                                    }

                                    StyledText {
                                        text: `${Math.round(devDelegate.devBattery * 100)}%`
                                        font.family: Typo.value.fontFamily
                                        font.pixelSize: Typo.label.pixelSize
                                        font.features: Typo.value.features
                                        color: HudTokens.colCyan
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: devArea
                            Layout.preferredWidth: 88
                            Layout.preferredHeight: 32
                            enabled: !!devDelegate.modelData && (!root.pendingAddress || devDelegate.pending && devDelegate.modelData.pairing) && (!devDelegate.busy || devDelegate.modelData.pairing) && !devDelegate.modelData.blocked
                            opacity: enabled ? 1 : 0.6
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (devDelegate.modelData?.pairing) {
                                    devDelegate.modelData.cancelPair()
                                    root.finish("Pairing cancelled")
                                    return
                                }
                                if (devDelegate.modelData && !devDelegate.busy && !root.pendingAddress) {
                                    root.stopScan()
                                    root.forgetAddress = ""
                                    root.feedback = ""
                                    root.pendingAddress = devDelegate.address
                                    operationTimeout.restart()
                                    if (devDelegate.isConnected) {
                                        root.pendingLabel = "Disconnecting…"
                                        devDelegate.modelData.disconnect();
                                    } else if (!devDelegate.isPaired) {
                                        root.pendingLabel = "Pairing…"
                                        devDelegate.modelData.pair()
                                    } else {
                                        root.pendingLabel = "Connecting…"
                                        devDelegate.modelData.connect();
                                    }
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: HudTokens.radiusSmall
                                color: devDelegate.isConnected
                                    ? (parent.containsMouse ? ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25) : ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha40))
                                    : (parent.containsMouse ? HudTokens.colCyan : HudTokens.colCyan)
                                border.width: devDelegate.isConnected ? 1 : 0
                                border.color: HudTokens.colPink

                                StyledText {
                                    anchors.centerIn: parent
                                    text: devDelegate.modelData?.pairing ? "Cancel" : devDelegate.busy ? "…" : devDelegate.isConnected ? "Disconnect" : devDelegate.isPaired ? "Connect" : "Pair"
                                    font.family: Typo.value.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.weight: Font.DemiBold
                                    color: devDelegate.isConnected ? HudTokens.colPink : HudTokens.colBackground
                                }
                            }
                        }

                        MouseArea {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 32
                            opacity: devDelegate.isPaired ? 1 : 0
                            enabled: devDelegate.isPaired && !root.pendingAddress && !devDelegate.busy
                            ToolTip.visible: containsMouse && enabled
                            ToolTip.text: root.forgetAddress === devDelegate.address ? "Click again to forget" : "Forget device"
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (devDelegate.modelData && devDelegate.modelData.forget) {
                                    if (root.forgetAddress !== devDelegate.address) {
                                        root.forgetAddress = devDelegate.address
                                        forgetTimeout.restart()
                                        return
                                    }
                                    root.forgetAddress = ""
                                    devDelegate.modelData.forget();
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: HudTokens.radiusSmall
                                color: parent.containsMouse ? ColorUtils.applyAlpha(HudTokens.colMuted, HudTokens.alpha40) : "transparent"
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: root.forgetAddress === devDelegate.address ? "check" : "close"
                                    iconSize: 14
                                    color: HudTokens.colDim
                                }
                            }
                        }
                    }
                }
            }

            StyledText {
                visible: BluetoothStatus.enabled
                text: root.feedback || root.pendingLabel || (Bluetooth.defaultAdapter?.discovering ? "Looking for nearby devices…" : "Refresh to find devices · Scan lasts 15 seconds")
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
            anchors.right: mainContainer.left
            anchors.rightMargin: -1
            rotation: 180
            anchors.bottom: mainContainer.bottom
            anchors.bottomMargin: HudTokens.gapsOut + 1 + 9 + 1.5 * 38 - root.margins.bottom - height / 2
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
