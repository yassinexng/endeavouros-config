import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
Button {
    id: tile
    property string homeDir: Quickshell.env("HOME") || ""
    text: qsTr("Phone …")
    Accessible.name: text
    property string details: "Checking phone…"
    ToolTip.visible: hovered
    ToolTip.delay: 350
    ToolTip.text: details
    implicitHeight: 28
    onClicked: { if (!poll.running) poll.running = true }
    Process {
        id: poll
        command: ["python3", tile.homeDir + "/.config/quickshell/inkit/modules/ii/bar/phonebridge/phone-status.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    tile.text = d.text || qsTr("Phone ?")
                    tile.details = d.details || "Click to refresh"
                } catch (e) { tile.text = qsTr("Phone ?") }
            }
        }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!poll.running) poll.running = true }
}
