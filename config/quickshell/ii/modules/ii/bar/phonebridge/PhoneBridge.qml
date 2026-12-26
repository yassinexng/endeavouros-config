// Import this component inside an existing Quickshell panel.
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
Button {
    id: tile
    property string homeDir: Quickshell.env("HOME") || ""
    text: qsTr("Open phone")
    Accessible.name: text
    property string details: "Open phone · right click for virtual phone"
    ToolTip.visible: hovered
    ToolTip.text: details
    ToolTip.delay: 350
    implicitHeight: 28
    onClicked: if (!launch.running) launch.running = true
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: if (!virtualLaunch.running) virtualLaunch.running = true }
    Process { id: virtualLaunch; command: [tile.homeDir + "/.local/bin/phonectl", "open", "--virtual", "--json"] }
    Process {
        id: launch
        command: [tile.homeDir + "/.local/bin/phonectl", "open", "--json"]
        onRunningChanged: if (running) tile.text = "Opening…"
        onExited: (code, status) => { if (code !== 0) tile.text = "Check phone"; else poll.running = true }
    }
    Process {
        id: poll
        command: [tile.homeDir + "/.local/bin/phonectl", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    tile.text = d.online ? "Phone " + (d.battery ?? "?") + "%" + (d.charging ? " ⚡" : "") : "Pixel ○"
                    tile.details = (d.online ? d.path + " · " + d.latency_ms + " ms" : "Disconnected") + "\nClick: Phone · Right click: virtual phone"
                } catch (e) { tile.text = "Check phone" }
            }
        }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!poll.running) poll.running = true }
}
