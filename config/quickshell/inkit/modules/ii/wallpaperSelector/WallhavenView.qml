pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions
import qs.services

ColumnLayout {
    id: view
    spacing: 10
    property var results: []
    property string query: "mountains"
    property string tone: ""
    property string message: ""
    property int page: 1
    property int pages: 1
    property bool saving: false
    readonly property string helper: FileUtils.trimFileProtocol(Directories.scriptPath) + "/images/wallhaven.py"
    readonly property var selected: results[grid.currentIndex] ?? null

    function search(term, number, color = "") {
        if (job.running) return
        saving = false
        query = term.trim()
        tone = color
        field.text = query
        page = number
        message = "Searching Wallhaven…"
        results = []
        job.exec(["python3", "-I", helper, "search", query, String(page), tone])
    }
    function apply(item) {
        if (!item || job.running) return
        saving = true
        message = "Saving to Pictures/Ink…"
        job.exec(["python3", "-I", helper, "get", item.uid, item.ext])
    }
    Component.onCompleted: {
        search(query, 1)
        field.forceActiveFocus()
    }
    Process {
        id: job
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    if (data.error) { view.message = data.error; return }
                    if (view.saving) {
                        if (data.path?.startsWith(Wallpapers.inkFolder + "/wallhaven-")) Wallpapers.apply(data.path)
                        return
                    }
                    view.pages = Math.max(1, data.pages)
                    view.results = data.items
                    grid.currentIndex = data.items.length ? 0 : -1
                    grid.positionViewAtBeginning()
                    view.message = data.items.length ? "" : "No matches. Try a shorter search."
                } catch (err) { view.message = "Unable to load Wallhaven. Try again." }
            }
        }
    }
    component Choice: Button {
        id: button
        implicitHeight: 36
        implicitWidth: caption.implicitWidth + 26
        background: Rectangle {
            radius: 12
            color: button.down || button.hovered || button.activeFocus ? HudTokens.colSurfaceHigh : HudTokens.surfaceStep2
            border.color: button.activeFocus ? HudTokens.accent : HudTokens.edge
        }
        contentItem: Text {
            id: caption
            text: button.text
            font.pixelSize: 14
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: button.enabled ? HudTokens.accent : HudTokens.colMuted
        }
    }
    RowLayout {
        Layout.fillWidth: true
        TextField {
            id: field
            Layout.fillWidth: true
            implicitHeight: 40
            placeholderText: "Search SFW wallpapers…"
            maximumLength: 100
            color: HudTokens.colText
            placeholderTextColor: HudTokens.colMuted
            background: Rectangle { radius: 12; color: HudTokens.surfaceStep1; border.color: field.activeFocus ? HudTokens.accent : HudTokens.edge }
            onAccepted: view.search(text, 1)
            Keys.onDownPressed: grid.forceActiveFocus()
        }
        Choice { text: "Search"; enabled: !job.running; onClicked: view.search(field.text, 1) }
        Repeater {
            model: ["Mountains", "Minimalism", "Forest", "Sunset"]
            delegate: Choice {
                required property string modelData
                text: modelData
                enabled: !job.running
                onClicked: view.search(modelData.toLowerCase(), 1)
            }
        }
    }
    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        cellWidth: width / 3
        cellHeight: cellWidth * 9 / 16
        model: view.results
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        Keys.onReturnPressed: view.apply(view.selected)
        Keys.onEnterPressed: view.apply(view.selected)
        delegate: Item {
            id: tile
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            Rectangle {
                anchors.fill: parent; anchors.margins: 3
                color: HudTokens.surfaceStep2; radius: 8
                border.width: 2
                border.color: tile.GridView.isCurrentItem || pointer.containsMouse ? HudTokens.accent : "transparent"
                Text { anchors.centerIn: parent; color: HudTokens.colText; text: photo.status === Image.Error ? "Preview unavailable" : "…" }
                Image {
                    id: photo
                    anchors.fill: parent; anchors.margins: 4
                    asynchronous: true; cache: false
                    source: tile.modelData.thumb
                    sourceSize: Qt.size(400, 225)
                    fillMode: Image.PreserveAspectCrop
                }
                MouseArea {
                    id: pointer
                    anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { grid.currentIndex = tile.index; grid.forceActiveFocus() }
                    onDoubleClicked: view.apply(tile.modelData)
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Choice { text: "‹ Prev"; enabled: !job.running && view.page > 1; onClicked: view.search(view.query,view.page - 1,view.tone) }
        Text { text: `${view.page} / ${view.pages}`; color: Appearance.colors.colOnLayer0 }
        Choice { text: "Next ›"; enabled: !job.running && view.page < view.pages; onClicked: view.search(view.query,view.page + 1,view.tone) }
        Rectangle { width: 16; height: 16; radius: 8; color: view.tone || view.selected?.color || HudTokens.accent; border.color: HudTokens.colMuted }
        Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            color: Appearance.colors.colOnLayer0
            text: view.message || `Wallhaven  ·  SFW  ·  ${view.selected?.resolution ?? ""}`
        }
        Choice { text: "Match desktop"; enabled: !job.running; onClicked: view.search(field.text, 1, HudTokens.wallTint.toString()) }
        Choice { text: "Similar tones"; enabled: !!view.selected && !job.running; onClicked: view.search(view.query, 1, view.selected.color) }
        Choice { text: "Save & apply"; enabled: !!view.selected && !job.running; onClicked: view.apply(view.selected) }
    }
}
