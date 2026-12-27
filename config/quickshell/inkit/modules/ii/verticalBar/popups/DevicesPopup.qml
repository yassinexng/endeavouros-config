import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

RailPanel {
    id: panel
    visible: false
    color: "transparent"
    atStart: true
    naturalWidth: 332
    naturalHeight: rows.implicitHeight + 24
    WlrLayershell.namespace: "quickshell:devicesPopup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property string phoneCtl: Quickshell.env("HOME") + "/.local/bin/phonectl"
    property string desktop: "Checking Tailscale…"
    property string phone: "Checking connection…"
    property string phoneVpn: "Checking Tailscale…"
    property bool phoneReady: false
    property bool pcReady: false
    property string phoneError: ""
    function peerState(self, peer) {
        if (!self?.Online) return "Tailscale is off on this laptop"
        if (!peer) return "Not set up on this laptop"
        if (peer.Online) return "Online via Tailscale"
        const days = Math.floor((Date.now() - new Date(peer.LastSeen)) / 86400000)
        if (!(days >= 0 && days < 3650)) return "Offline"
        return "Offline · last seen " + (days === 0 ? "today" : days === 1 ? "yesterday" : days + " days ago")
    }
    Connections {
        target: GlobalStates
        function onPanelRequested(name) { if (name !== 'devices') panel.visible = false }
    }
    function setup(mode) {
        Quickshell.execDetached(["alacritty", "--hold", "--title", "Connect Phone", "-e", panel.phoneCtl, mode])
        panel.visible = false
    }
    function refresh() {
        if (!peers.running) peers.running = true
        if (!pixel.running && !launch.running) pixel.running = true
    }
    function terminal(command) {
        Quickshell.execDetached(["alacritty", "--hold", "-e", command, "desktop-ts"])
        panel.visible = false
    }
    onVisibleChanged: {
        if (visible) {
            GlobalStates.closeDockPopups('devices')
            phoneError = ""
            GlobalFocusGrab.addDismissable(panel)
            refresh()
        } else GlobalFocusGrab.removeDismissable(panel)
    }
    Connections {
        target: GlobalFocusGrab
        function onDismissed() { panel.visible = false }
    }
    IpcHandler {
        target: "devicesPopup"
        function toggle(): void { panel.visible = !panel.visible }
        function open(): void { panel.visible = true }
        function close(): void { panel.visible = false }
    }
    Timer { running: panel.visible; repeat: true; interval: 20000; onTriggered: panel.refresh() }
    Process {
        id: peers
        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const state = JSON.parse(text)
                    const pixelPeer = Object.values(state.Peer || {}).find(p => p.Tags?.includes("tag:phone") && p.TailscaleIPs?.includes(Quickshell.env("INK_PHONE_IP")))
                    panel.phoneVpn = panel.peerState(state.Self, pixelPeer)
                    const pc = Object.values(state.Peer || {}).find(p => p.TailscaleIPs?.includes(Quickshell.env("INK_DESKTOP_IP")))
                    panel.desktop = panel.peerState(state.Self, pc)
                    panel.pcReady = !!state.Self?.Online && !!pc?.Online
                } catch (err) { panel.pcReady = false; panel.desktop = panel.phoneVpn = "Status unavailable" }
            }
        }
    }
    Process {
        id: pixel
        command: [panel.phoneCtl, "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const p = JSON.parse(text)
                    panel.phoneReady = !!p.online
                    const heat = p.battery_c == null ? "" : " · " + p.battery_c + "°C"
                    panel.phone = p.online ? [p.path, p.latency_ms + " ms", (p.battery ?? "?") + "%"].join(" · ") + heat : ""
                    if (p.online) panel.phoneError = ""
                } catch (err) { panel.phoneReady = false; panel.phone = ""; panel.phoneError = "Phone helper unavailable" }
            }
        }
    }
    Process {
        id: launch
        command: [panel.phoneCtl, "open", "--json"]
        onExited: (code, status) => {
            if (code === 0) panel.visible = false
            else panel.phoneError = "No connection. Plug in USB or pair again"
        }
    }
    Rectangle {
        anchors.fill: parent
        focus: panel.visible
        Keys.onEscapePressed: panel.visible = false
        radius: HudTokens.radiusLarge
        gradient: Depth.surfaceGradient
        border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha40)
        ColumnLayout {
            id: rows
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            spacing: 5
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                MaterialSymbol { text: "devices"; iconSize: 22; color: HudTokens.colCyan }
                StyledText {
                    text: "Connect to devices"
                    font.family: Typo.header.fontFamily
                    font.pixelSize: Typo.header.pixelSize
                    font.weight: Typo.header.weight
                    color: HudTokens.colTextHigh
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }
                RippleButton {
                    id: devicesCloseButton
                    implicitWidth: 28; implicitHeight: 28
                    buttonRadius: HudTokens.radiusLarge
                    colBackground: "transparent"
                    colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18)
                    colRipple: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25)
                    Accessible.name: "Close"
                    onClicked: panel.visible = false
                    contentItem: MaterialSymbol { text: "close"; iconSize: 16; color: devicesCloseButton.hovered ? HudTokens.colPink : HudTokens.colMuted; anchors.centerIn: parent }
                }
            }
            PopupRow {
                Layout.fillWidth: true
                iconName: "smartphone"; iconColor: panel.phoneReady ? HudTokens.colCyan : HudTokens.colMuted
                title: panel.phoneReady ? "Open phone screen" : "Connect phone"
                subtitle: launch.running ? "Connecting…" : panel.phoneReady ? panel.phone : panel.phoneError || panel.phoneVpn
                enabled: !launch.running
                onClicked: { panel.phoneError = ""; launch.running = true }
            }
            PopupRow {
                Layout.fillWidth: true
                iconName: panel.pcReady ? "terminal" : "computer"; iconColor: panel.pcReady ? HudTokens.colCyan : HudTokens.colMuted
                title: panel.pcReady ? "Open desktop terminal" : "Check desktop again"
                subtitle: peers.running ? "Checking…" : panel.desktop
                onClicked: if (panel.pcReady) panel.terminal("ssh"); else panel.refresh()
            }
            PopupRow {
                Layout.fillWidth: true
                iconName: "folder_open"; iconColor: HudTokens.colCyan
                visible: panel.pcReady
                title: "Browse desktop files"; subtitle: "Opens SFTP in a terminal"
                onClicked: panel.terminal("sftp")
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
            }
            PopupRow {
                Layout.fillWidth: true
                iconName: "wifi"; iconColor: HudTokens.colText
                title: "Pair phone over Wi-Fi"; subtitle: "First time, or after the port changes"
                onClicked: panel.setup("pair")
            }
            PopupRow {
                Layout.fillWidth: true
                iconName: "wifi_tethering"; iconColor: HudTokens.colText
                title: "Set up phone hotspot"; subtitle: "Needs USB after a phone restart"
                onClicked: panel.setup("hotspot")
            }
        }
    }
}
