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
    property bool setupTab: true
    readonly property bool linked: phoneReady || pcReady
    onLinkedChanged: if (!linked) setupTab = true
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
            setupTab = true
            pcReady = phoneReady = false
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
                    panel.phoneVpn = state.Self?.Online && pixelPeer?.Online ? "Tailscale online" : "Tailscale offline"
                    const pc = Object.values(state.Peer || {}).find(p => p.TailscaleIPs?.includes(Quickshell.env("INK_DESKTOP_IP")))
                    panel.desktop = !state.Self?.Online ? "Tailscale disconnected" : pc?.Online ? "Online via Tailscale" : "Offline on Tailscale"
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
                    panel.phone = p.online ? p.path + " · " + p.latency_ms + " ms · " + (p.battery ?? "?") + "%" + heat : p.retry_s > 0 ? "Retry in ≤" + p.retry_s + "s · Click to retry now" : "Disconnected · Click to retry"
                } catch (err) { panel.phoneReady = false; panel.phone = "Check phone authorization" }
            }
        }
    }
    Process {
        id: launch
        command: [panel.phoneCtl, "open", "--json"]
        onExited: (code, status) => {
            if (code === 0) panel.visible = false
            else panel.phone = "Check USB or wireless debugging"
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
            RowLayout {
                Layout.fillWidth: true
                Chip { Layout.fillWidth: true; text: 'Set up'; selected: panel.setupTab; onClicked: panel.setupTab = true }
                Chip { Layout.fillWidth: true; text: 'Connected'; enabled: panel.linked; selected: !panel.setupTab; onClicked: panel.setupTab = false }
            }
            PopupRow {
                visible: panel.setupTab
                Layout.fillWidth: true
                iconName: panel.linked ? 'check_circle' : 'refresh'
                title: panel.linked ? 'View connected devices' : 'Check connection'
                subtitle: pixel.running || peers.running ? 'Checking…' : panel.linked ? 'Ready to use' : 'Connect via USB, Wi-Fi or Tailscale'
                onClicked: { if (panel.linked) panel.setupTab = false; else panel.refresh() }
            }
            PopupRow {
                visible: !panel.setupTab && panel.phoneReady
                Layout.fillWidth: true
                iconName: "smartphone"; iconColor: HudTokens.colCyan
                title: "Phone · " + panel.phoneVpn; subtitle: launch.running ? "Connecting…" : panel.phone
                onClicked: if (!launch.running) launch.running = true
            }
            PopupRow {
                Layout.fillWidth: true
                iconName: "wifi"; iconColor: HudTokens.colCyan
                visible: panel.setupTab
                title: "Pair phone over Wi-Fi"; subtitle: "Pair or update the debugging port"
                onClicked: panel.setup("pair")
            }
            PopupRow {
                Layout.fillWidth: true
                iconName: "wifi_tethering"; iconColor: HudTokens.colCyan
                visible: panel.setupTab
                title: "Phone hotspot setup"; subtitle: "Restore after restart with USB"
                onClicked: panel.setup("hotspot")
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                visible: !panel.setupTab && panel.pcReady
                color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
            }
            PopupRow {
                Layout.fillWidth: true
                iconName: "terminal"; iconColor: HudTokens.colViolet
                visible: !panel.setupTab && panel.pcReady
                title: "Desktop terminal"; subtitle: panel.desktop
                onClicked: panel.terminal("ssh")
            }
            PopupRow {
                Layout.fillWidth: true
                iconName: "folder_open"; iconColor: HudTokens.colViolet
                visible: !panel.setupTab && panel.pcReady
                title: "Desktop files"; subtitle: "SFTP"
                onClicked: panel.terminal("sftp")
            }
        }
    }
}
