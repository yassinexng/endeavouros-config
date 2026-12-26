pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "popups" as Panels

Item {
    id: rail
    implicitWidth: 54
    readonly property var monitor: Hyprland.monitorFor(rail.QsWindow.window?.screen ?? Quickshell.screens[0])
    readonly property int current: monitor?.activeWorkspace?.id ?? 1
    readonly property int firstWorkspace: current > 5 ? 6 : 1
    readonly property int slotCount: 5
    readonly property var occupiedWorkspaces: {
        const ids = new Set()
        for (const win of HyprlandData.windowList ?? []) ids.add(win?.workspace?.id)
        return ids
    }
    readonly property int step: Math.min(32, Math.max(22, Math.floor((height / 2 - 235) / 5)))
    readonly property var player: MprisController.activePlayer
    readonly property bool micMuted: !!Audio.source?.audio?.muted
    property bool cameraOff: false

    function go(id) {
        Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.focus({workspace=${id}})`])
    }

    Rectangle {
        anchors.fill: parent
        topLeftRadius: 0
        bottomLeftRadius: 0
        topRightRadius: 16
        bottomRightRadius: 16
        color: HudTokens.colBackground
        border.width: 1; border.color: HudTokens.edge
    }

    component Action: AbstractButton {
        id: key
        required property string glyph
        required property string label
        property color tone: HudTokens.colText
        property bool selected: false
        width: 38
        height: 38
        padding: 0
        hoverEnabled: true
        Accessible.name: label
        RailHint { target: key; label: key.label; showing: key.hovered && key.enabled && !key.down && !key.selected }
        scale: down ? .92 : 1
        Behavior on scale { NumberAnimation { duration: Motion.fast; easing.type: Easing.OutCubic } }
        background: Rectangle {
            radius: width / 2
            color: key.hovered || key.selected ? HudTokens.colSurfaceHigh : "transparent"
            Behavior on color { ColorAnimation { duration: Motion.fast } }
        }
        contentItem: MaterialSymbol {
            text: key.glyph
            color: key.selected || key.hovered ? HudTokens.accent : key.tone
            iconSize: 21
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            Behavior on color { ColorAnimation { duration: Motion.fast } }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    FileView {
        id: cameraState
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/noctalia-camera-state"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: rail.cameraOff = text().trim() === "OFF"
    }
    Panels.DevicesPopup { id: devices; screen: rail.QsWindow.window?.screen ?? Quickshell.screens[0] }

    Rectangle {
        id: privacy
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: workspaces.bottom
        anchors.topMargin: 12
        width: 40
        height: expanded ? 154 : 40
        radius: 20
        color: HudTokens.surfaceStep2
        clip: true
        property bool pinned: false
        property bool hoverOpen: false
        readonly property bool expanded: pinned || hoverOpen || devices.visible
        Behavior on height { NumberAnimation { duration: Motion.glide; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.expressiveCurve } }
        HoverHandler {
            id: overPill
            onHoveredChanged: {
                if (hovered) { retract.stop(); reveal.restart() }
                else { reveal.stop(); retract.restart() }
            }
        }
        Timer { id: reveal; interval: 145; onTriggered: privacy.hoverOpen = true }
        Timer { id: retract; interval: 230; onTriggered: privacy.hoverOpen = false }
        Column {
            x: 1; y: 1
            Action {
                id: trigger
                glyph: privacy.pinned ? "expand_less" : "devices"
                label: "Devices and privacy"
                tone: HudTokens.accent
                onClicked: {
                    reveal.stop()
                    privacy.pinned = !privacy.pinned
                    privacy.hoverOpen = false
                    if (!privacy.pinned) devices.visible = false
                }
            }
            Action {
                glyph: "sync_alt"; label: "Connect to devices"
                selected: devices.visible
                enabled: privacy.expanded
                onClicked: devices.visible = !devices.visible
            }
            Action {
                glyph: rail.cameraOff ? "videocam_off" : "videocam"
                label: rail.cameraOff ? "Enable camera" : "Disable camera"
                tone: rail.cameraOff ? HudTokens.colPink : HudTokens.colText
                enabled: privacy.expanded
                onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/noctalia-camera-toggle"])
            }
            Action {
                glyph: rail.micMuted ? "mic_off" : "mic"
                label: rail.micMuted ? "Unmute microphone" : "Mute microphone"
                tone: rail.micMuted ? HudTokens.colPink : HudTokens.colText
                enabled: privacy.expanded
                onClicked: Audio.toggleMicMute()
            }
        }
    }

    Item {
        id: workspaces
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        width: 40; height: rail.step * rail.slotCount
        Behavior on height { NumberAnimation { duration: Motion.glide; easing.type: Easing.OutQuart } }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: rail.current >= rail.firstWorkspace && rail.current < rail.firstWorkspace + rail.slotCount
            width: 31; height: rail.step - 3; radius: 10
            y: (rail.current - rail.firstWorkspace) * rail.step + 1.5
            color: HudTokens.accent
            Behavior on y { NumberAnimation { duration: Effects.duration(stage.timing.switchMs); easing.type: Easing.BezierSpline; easing.bezierCurve: stage.timing.curve } }
        }
        Repeater {
            model: rail.slotCount
            delegate: MouseArea {
                id: slot
                required property int index
                readonly property int number: rail.firstWorkspace + index
                readonly property bool current: number === rail.current
                readonly property bool occupied: rail.occupiedWorkspaces.has(number)
                width: rail.width; anchors.horizontalCenter: parent.horizontalCenter; height: rail.step; y: index * rail.step
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: rail.choose(slot.number)
                Accessible.role: Accessible.Button
                Accessible.name: "Workspace " + number + (current ? ", current" : occupied ? ", occupied" : ", empty")
                Accessible.onPressAction: rail.choose(number)
                Rectangle {
                    anchors.centerIn: parent
                    width: 31; height: rail.step - 3; radius: 10
                    color: HudTokens.colSurfaceHigh
                    opacity: slot.containsMouse && !slot.current ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Motion.fast } }
                }
                Text {
                    anchors.centerIn: parent
                    text: slot.number
                    font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold
                    color: slot.current ? HudTokens.colBackground : slot.containsMouse || slot.occupied ? HudTokens.colWhite : HudTokens.colMuted
                    Behavior on color { ColorAnimation { duration: Motion.fast } }
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: (slot.width-40)/2; width: 3; height: 3; radius: 1.5
                    color: HudTokens.accent
                    opacity: slot.occupied && !slot.current ? .65 : 0
                    Behavior on opacity { NumberAnimation { duration: Motion.fast } }
                }
            }
        }
        WheelHandler {
            onWheel: event => {
                if (!event.angleDelta.y) return
                const next = Math.max(1, Math.min(10, rail.current - Math.sign(event.angleDelta.y)))
                if (next !== rail.current) rail.go(next)
            }
        }
    }

    // The clock is the fixed centre; neither playback nor privacy moves it.
    MouseArea {
        id: clock
        anchors.centerIn: parent
        width: 44; height: 72
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: GlobalStates.calendarPopupOpen = !GlobalStates.calendarPopupOpen
        Accessible.role: Accessible.Button
        Accessible.name: "Calendar, " + DateTime.english.toString(DateTime.clock.date, "dddd d MMMM, hh:mm")
        Accessible.onPressAction: GlobalStates.calendarPopupOpen = !GlobalStates.calendarPopupOpen
        RailHint {
            target: clock
            showing: clock.containsMouse && !GlobalStates.calendarPopupOpen
            label: DateTime.english.toString(DateTime.clock.date, "dddd, d MMMM yyyy")
        }
        Rectangle {
            anchors.fill: parent
            radius: 14; color: HudTokens.surfaceStep2
            border.width: 1; border.color: HudTokens.edge
            opacity: clock.containsMouse || GlobalStates.calendarPopupOpen ? 1 : 0.56
            Behavior on opacity { NumberAnimation { duration: Motion.fast } }
        }
        Column {
            anchors.centerIn: parent
            spacing: 0
            Repeater {
                model: 3
                delegate: Text {
                    required property int index
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: DateTime.english.toString(DateTime.clock.date, ["hh", "mm", "ddd"][index]).toUpperCase()
                    font.family: "Inter"; font.pixelSize: index === 2 ? 10 : 21
                    font.weight: index === 0 ? Font.DemiBold : Font.Medium
                    font.features: ({"tnum": 1})
                    font.letterSpacing: index === 2 ? 1 : -.6
                    color: index === 0 ? HudTokens.colWhite : index === 1 ? HudTokens.accent : HudTokens.colDim
                }
            }
        }
    }
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: clock.top
        anchors.bottomMargin: 9
        width: 46; height: 46
        CircularProgress {
            anchors.centerIn: parent
            implicitSize: 46; lineWidth: 2; gapAngle: 0
            visible: rail.player?.length > 0
            value: MprisController.progress
            colPrimary: HudTokens.accent
            colSecondary: "#40ffffff"
            enableAnimation: false
        }
        ClippingRectangle {
            anchors.centerIn: parent
            width: 36; height: 36
            radius: 18; color: HudTokens.surfaceStep2
            MaterialSymbol { anchors.centerIn: parent; text: "music_note"; color: HudTokens.accent; visible: art.status !== Image.Ready }
            Image {
                id: art
                anchors.fill: parent
                source: Appearance.coverSource
                sourceSize: Qt.size(96,96)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                scale: artMouse.containsMouse ? 1.1 : 1
                Behavior on scale { NumberAnimation { duration: Motion.glide; easing.type: Easing.OutQuart } }
            }
            MouseArea {
                id: artMouse
                anchors.fill: parent; hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                RailHint {
                    target: artMouse
                    showing: artMouse.containsMouse && !GlobalStates.mediaPopupOpen
                    label: [rail.player?.trackTitle, rail.player?.trackArtist].filter(Boolean).join(" · ") || "Music controls"
                }
                onClicked: event => {
                    if (event.button === Qt.RightButton) rail.player?.togglePlaying()
                    else if (event.button === Qt.MiddleButton) rail.player?.next()
                    else GlobalStates.mediaPopupOpen = !GlobalStates.mediaPopupOpen
                }
                onWheel: event => {
                    if (!event.angleDelta.y) return
                    if (rail.player?.volumeSupported && rail.player?.canControl)
                        rail.player.volume = Math.min(1, Math.max(0, rail.player.volume + (event.angleDelta.y > 0 ? .05 : -.05)))
                    else if (event.angleDelta.y > 0) Audio.incrementVolume()
                    else Audio.decrementVolume()
                }
            }
        }
    }
    Action {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: clock.bottom
        anchors.topMargin: 5
        glyph: "power_settings_new"; label: "Session controls"
        selected: GlobalStates.sessionOpen
        onClicked: GlobalStates.sessionOpen = !GlobalStates.sessionOpen
    }

    InkStage { id: stage }
    function choose(number) {
        stage.navigate(number)
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 9
        RailControl {
            readonly property var output: Audio.sink?.audio
            readonly property int level: Math.round((output?.volume ?? 0) * 100)
            label: !output ? "Audio mixer" : output.muted ? "Volume · Muted" : `Volume · ${level}%`
            glyph: !output || output.muted ? "volume_off" : level === 0 ? "volume_mute" : level < 50 ? "volume_down" : "volume_up"
            ink: output?.muted ? HudTokens.colPink : HudTokens.colText
            selected: GlobalStates.volumePopupOpen
            onActivate: GlobalStates.volumePopupOpen = !GlobalStates.volumePopupOpen
        }
        RailControl {
            label: !Network.wifiEnabled ? "Wi-Fi off" : Network.wifiConnecting ? "Connecting…" : Network.active ? `${Network.active.ssid} · ${Network.active.strength}%` : Network.wifiScanning ? "Scanning…" : "Wi-Fi · Disconnected"
            selected: GlobalStates.wifiPopupOpen
            glyph: !Network.wifiEnabled ? "wifi_off" : !Network.active ? "wifi_find" : Network.active.strength < 35 ? "wifi_1_bar" : Network.active.strength < 65 ? "wifi_2_bar" : "wifi"
            ink: Network.wifiEnabled ? HudTokens.colText : HudTokens.colMuted
            onActivate: GlobalStates.wifiPopupOpen = !GlobalStates.wifiPopupOpen
        }
        RailControl {
            label: "Bluetooth · " + (BluetoothStatus.connected ? "Connected" : BluetoothStatus.enabled ? "On" : "Off")
            selected: GlobalStates.bluetoothPopupOpen
            glyph: BluetoothStatus.connected ? "bluetooth_connected" : BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled"
            ink: BluetoothStatus.connected ? HudTokens.accent : BluetoothStatus.enabled ? HudTokens.colText : HudTokens.colMuted
            onActivate: GlobalStates.bluetoothPopupOpen = !GlobalStates.bluetoothPopupOpen
        }
        RailControl {
            id: battery
            label: Battery.available ? `${Math.round(Battery.percentage * 100)}% · ${Battery.isCharging ? "Charging" : "Power profiles"}` : "Power profiles"
            selected: GlobalStates.batteryPopupOpen
            glyph: ""
            onActivate: GlobalStates.batteryPopupOpen = !GlobalStates.batteryPopupOpen
            Text {
                anchors.centerIn: parent
                text: Battery.available ? Math.round(Battery.percentage * 100) + "%" : "—"
                font.features: ({"tnum": 1})
                color: battery.containsMouse || battery.selected || Battery.isCharging ? HudTokens.accent : Battery.percentage < .2 ? HudTokens.colPink : HudTokens.colText
                font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold
                Behavior on color { ColorAnimation { duration: Motion.fast } }
            }
        }
    }
}
