pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import qs

Rectangle {
    id: panel
    width: 530; height: 440; radius: 22
    color: HudTokens.cardInk
    border.width: 1; border.color: HudTokens.edge
    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/ink-stats"
    property var stats: ({rows:[]})
    readonly property string kernel: stats.kernel ?? "Linux"
    property var history: []
    property var pending: null
    property string message: ""
    Loader {
        x: 466; y: 13; width: 48; height: 48
        active: visible && InkFx.clearDesk && InkFx.on('globe') && !panel.pending
        sourceComponent: InkSphere { tint: HudTokens.accent }
    }
    function rate(value) {
        if (value == null) return "—"
        if (value < 1024) return value + " B/s"
        return value >= 1048576 ? (value / 1048576).toFixed(1) + " MiB/s" : Math.round(value / 1024) + " KiB/s"
    }
    function icon(name) {
        if (/firefox|chrome|brave|browser/i.test(name)) return "language"
        if (/spotify|player|vlc|audio|pipewire/i.test(name)) return "graphic_eq"
        if (/terminal|alacritty|kitty|bash|zsh/i.test(name)) return "terminal"
        if (/code|java|python|node|rust/i.test(name)) return "code"
        if (/hypr|shell|wayland|xorg/i.test(name)) return "desktop_windows"
        return "memory"
    }
    Process {
        id: sampler
        running: panel.visible && !GlobalStates.suspendSampling && !GlobalStates.economize && !restartSampler.running
        command: [panel.helper]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const sample = JSON.parse(line)
                    panel.stats = sample
                    panel.history = panel.history.slice(-39).concat([sample.rx + sample.tx])
                    if (graph.visible) graph.requestPaint()
                } catch (err) { panel.message = "Sample unavailable" }
            }
        }
        onExited: (code, status) => { if (code !== 0 && !GlobalStates.suspendSampling) restartSampler.restart() }
    }
    Timer { id: restartSampler; interval: 15000 }
    Process {
        id: endTask
        onExited: (code, status) => {
            panel.message = code === 0 ? "Termination requested" : "Process changed or protected"
            reset.restart()
        }
    }
    Timer { id: reset; interval: 5000; onTriggered: { panel.pending = null; panel.message = "" } }

    component Cell: Text {
        textFormat: Text.PlainText
        color: HudTokens.colText
        font.family: "Inter"; font.pixelSize: 13
        font.features: ({"tnum":1})
        horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    Row {
        x: 22; y: 18; spacing: 8
        Repeater {
            model: ["CPU","GPU","RAM","TEMP"]
            delegate: Column {
                id: block
                required property string modelData
                readonly property var value: panel.stats[modelData.toLowerCase()]
                width: 116; spacing: 4
                Cell { text: block.modelData; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 1.2; color: HudTokens.colDim }
                Cell {
                    text: block.modelData === "GPU" && panel.stats.sleeping ? "Sleep" : block.value == null ? "—" : block.value + (block.modelData === "TEMP" ? "°C" : "%")
                    font.pixelSize: 25; font.weight: Font.Medium
                    color: block.value >= 90 ? HudTokens.colPink : HudTokens.colTextHigh
                }
            }
        }
    }
    Row {
        x: 22; y: 86
        Repeater {
            model: ["PROCESS", "PID", "CPU ↓", "GPU", "MEM", ""]
            delegate: Cell {
                required property string modelData
                required property int index
                width: [155,64,68,55,84,60][index]
                text: modelData; font.pixelSize: 10; font.weight: Font.DemiBold; font.letterSpacing: .9
                horizontalAlignment: index === 0 ? Text.AlignLeft : Text.AlignRight
                color: index === 2 ? HudTokens.accent : HudTokens.colDim
            }
        }
    }
    Column {
        x: 22; y: 106
        Repeater {
            model: 7
            delegate: Row {
                id: line
                required property int index
                readonly property var proc: panel.stats.rows[index]
                height: 34; visible: !!proc
                Item {
                    width: 155; height: 34
                    MaterialSymbol { anchors.verticalCenter: parent.verticalCenter; text: panel.icon(line.proc?.name ?? ""); iconSize: 17; color: HudTokens.accent }
                    Cell { x: 25; width: 128; height: parent.height; horizontalAlignment: Text.AlignLeft; text: line.proc?.name ?? "" }
                }
                Cell { width: 64; height: 34; text: line.proc?.pid ?? ""; color: HudTokens.colDim; font.pixelSize: 12 }
                Cell { width: 68; height: 34; text: (line.proc?.cpu ?? 0).toFixed(1) + "%" }
                Cell { width: 55; height: 34; text: line.proc?.gpu == null ? "—" : line.proc.gpu + "%"; color: HudTokens.colDim }
                Cell { width: 84; height: 34; text: line.proc?.mem >= 1024 ? (line.proc.mem/1024).toFixed(1)+" GiB" : (line.proc?.mem ?? 0)+" MiB" }
                MouseArea {
                    width: 60; height: 34; hoverEnabled: true
                    enabled: !!line.proc?.allowed && !endTask.running && !panel.pending
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    property var picked: null
                    onPressed: picked = line.proc
                    onClicked: {
                        if (!picked || picked.pid !== line.proc?.pid || picked.born !== line.proc?.born) return
                        panel.pending = picked
                        reset.restart()
                    }
                    Cell {
                        anchors.fill: parent; text: line.proc?.allowed ? "Kill" : "—"
                        color: parent.containsMouse ? HudTokens.colPink : HudTokens.colMuted
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
    Row {
        x: 22; y: 357; height: 60; spacing: 18
        visible: !panel.pending && !panel.message
        Column {
            width: 137; spacing: 6
            Cell { text: "NETWORK"; color: HudTokens.colDim; font.pixelSize: 10; font.letterSpacing: 1.1 }
            Cell { text: "↓  " + panel.rate(panel.stats.rx); font.pixelSize: 12 }
            Cell { text: "↑  " + panel.rate(panel.stats.tx); font.pixelSize: 12; color: HudTokens.colDim }
        }
        Canvas {
            id: graph
            onVisibleChanged: if (visible && available) requestPaint()
            width: 174; height: 42; anchors.verticalCenter: parent.verticalCenter
            onPaint: {
                const ctx = getContext("2d"), values = panel.history
                ctx.clearRect(0,0,width,height)
                const peak = Math.max(1024, ...values)
                ctx.beginPath(); ctx.lineWidth = 1.8; ctx.strokeStyle = HudTokens.accent
                ctx.moveTo(0,height-3)
                for (let i=0;i<values.length;i++) ctx.lineTo(width*(40-values.length+i)/39, height-3-(height-6)*values[i]/peak)
                ctx.stroke()
            }
        }
        Column {
            width: 139; spacing: 10
            Cell { width: parent.width; text: "NVMe  /"; color: HudTokens.colDim; font.pixelSize: 11; font.letterSpacing: 1 }
            Cell { width: parent.width; text: (panel.stats.free ?? "—") + " GiB free"; font.pixelSize: 15 }
        }
    }
    RowLayout {
        x: 22; y: 362; width: 486; height: 48
        visible: !!panel.pending || !!panel.message
        Cell {
            Layout.fillWidth: true; horizontalAlignment: Text.AlignLeft
            text: panel.pending ? `End ${panel.pending.name} (PID ${panel.pending.pid})?` : panel.message
        }
        Button { visible: !!panel.pending; text: "Cancel"; onClicked: panel.pending = null }
        Button {
            visible: !!panel.pending; text: "End process"
            onClicked: {
                const p = panel.pending
                if (!p || !p.allowed) return
                panel.pending = null
                endTask.command = [panel.helper,"--end",String(p.pid),String(p.born)]
                endTask.running = true
            }
        }
    }
}
