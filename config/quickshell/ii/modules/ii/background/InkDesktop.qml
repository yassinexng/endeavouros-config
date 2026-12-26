pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: desk
    readonly property real factor: Math.min(1.18, width / 1640, height / 1030)
    readonly property string tasks: Quickshell.env("HOME") + "/.local/bin/ink-tasks"
    readonly property var player: MprisController.activePlayer
    readonly property var now: DateTime.clock.date
    readonly property string weather: {
        if (!Weather.data.lastRefresh) return "Weather unavailable"
        const desc = Weather.lastPayload?.current?.weatherDesc?.[0]?.value ?? ""
        return Weather.data.temp + (desc ? " · " + desc : "") + (Weather.usingCache ? " · cached" : "")
    }
    readonly property color paper: HudTokens.colTextHigh
    readonly property color soft: HudTokens.colDim
    readonly property color accent: HudTokens.accent
    readonly property color ink: HudTokens.cardInk
    property var snapshot: ({version:"", tasks:[], lists:[], name:"Today", path:""})
    readonly property var listCommand: [tasks, "--use", snapshot.name]
    property int removing: -1
    property bool taskError: false
    function change(action, number) {
        if (writer.running || switcher.running) return
        writer.command = [tasks, "--snapshot", "--use", snapshot.name, action, String(number), snapshot.version]
        writer.running = true
        removing = -1
    }
    function capture() { Quickshell.execDetached(listCommand.concat(["--quick"])) }
    function refresh() { refreshNote.restart() }
    readonly property int taskEditors: (HyprlandData.windowList ?? []).filter(w => w.class === "ink-tasks" || w.initialClass === "ink-tasks").length
    onTaskEditorsChanged: desk.refresh()
    function applySnapshot(text) {
        if (!text.trim()) return
        try {
            const data = JSON.parse(text)
            const switched = data.name !== snapshot.name
            const listsChanged = JSON.stringify(data.lists) !== JSON.stringify(snapshot.lists)
            if (!switched && data.version === snapshot.version && !listsChanged) return
            const scroll = todos.contentY - todos.originY
            removing = -1
            snapshot = data
            if (switched) {
                taskError = false
                pad.reply = ""; pad.attachment = ""; prompt.clear()
            }
            Qt.callLater(() => {
                if (switched) todos.positionViewAtBeginning()
                else todos.contentY = todos.originY + Math.max(0, Math.min(scroll, todos.contentHeight - todos.height))
                if (switched || listsChanged) tabs.positionViewAtIndex(data.lists.indexOf(data.name), ListView.Contain)
            })
        } catch (error) { taskError = true }
    }

    FileView {
        id: note
        path: desk.snapshot.path
        watchChanges: true
        onFileChanged: { reload(); desk.refresh() }
    }
    FileView {
        path: Quickshell.env("HOME") + "/Notes/.ink-active"
        watchChanges: true
        onFileChanged: { reload(); desk.refresh() }
    }
    Timer { id: refreshNote; interval: 45; onTriggered: { if (reader.running || writer.running || switcher.running) restart(); else reader.running = true } }
    Timer { id: forgetRemove; interval: 3500; onTriggered: desk.removing = -1 }
    Process {
        id: reader
        command: [desk.tasks, "--list"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: if (!writer.running && !switcher.running) desk.applySnapshot(text)
        }
    }
    Process {
        id: writer
        stdout: StdioCollector { onStreamFinished: desk.applySnapshot(text) }
        onExited: code => { desk.taskError = code !== 0; desk.refresh() }
    }

    component LabelText: Text {
        textFormat: Text.PlainText
        color: desk.paper
        font.family: "Inter"
        font.pixelSize: 14
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    component Glyph: AbstractButton {
        id: button
        required property string glyph
        required property string hint
        property bool lit: false
        hoverEnabled: true
        Accessible.name: hint
        implicitWidth: 32; implicitHeight: 32
        ToolTip.visible: hovered && !down
        ToolTip.delay: 500
        ToolTip.text: hint
        opacity: enabled ? 1 : .32
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        background: Rectangle { radius: width/2; color: button.down ? "#40ffffff" : button.hovered ? "#22ffffff" : "transparent"; Behavior on color { ColorAnimation { duration: button.down ? 0 : Motion.fast } } }
        contentItem: MaterialSymbol {
            text: button.glyph; color: button.lit || button.hovered ? desk.accent : desk.paper
            iconSize: 20; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        }
    }
    component Pill: Rectangle {
        id: pill
        required property string glyph
        required property string label
        signal clicked()
        implicitHeight: 32
        implicitWidth: Math.min(444, caption.implicitWidth + 48)
        radius: 12
        border.width: 1; border.color: HudTokens.edge
        color: hit.pressed ? HudTokens.surfaceStep3 : hit.containsMouse ? HudTokens.colSurfaceHigh : desk.ink
        Behavior on color { ColorAnimation { duration: Motion.fast } }
        MaterialSymbol { x: 12; anchors.verticalCenter: parent.verticalCenter; text: pill.glyph; color: desk.accent; iconSize: 16 }
        LabelText { id: caption; x: 34; width: parent.width - 46; anchors.verticalCenter: parent.verticalCenter; text: pill.label; font.pixelSize: 12; font.weight: Font.Medium }
        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    // The clock stays readable on bright prints without dimming the entire wallpaper.
    Rectangle {
        width: parent.width * .45; height: parent.height
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#7008121e" }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    Item {
        id: left
        x: HudTokens.dockWidth + Math.round(68*desk.factor); y: Math.round(68*desk.factor)
        width: 448; height: (desk.height-y)/desk.factor-50
        scale: desk.factor; transformOrigin: Item.TopLeft
        Row {
            spacing: 11
            MaterialSymbol { text: desk.now.getHours() >= 17 ? "light_mode" : "dark_mode"; iconSize: 18; anchors.verticalCenter: parent.verticalCenter; color: desk.accent }
            LabelText { text: DateTime.english.toString(desk.now,"dddd · dd MMMM yyyy").toUpperCase(); font.pixelSize: 13; font.weight: Font.DemiBold; font.letterSpacing: 2.1 }
        }
        LabelText {
            x: -6; y: 15; height: 147
            font.pixelSize: 134; font.weight: Font.Light; font.letterSpacing: -4
            font.features: ({"tnum":1})
            text: DateTime.time
        }
        Row {
            y: 173; spacing: 8
            Pill { glyph: "thermostat"; label: desk.weather; width: Math.min(210,implicitWidth); onClicked: Weather.getData() }
            Pill { glyph: "memory"; label: DateTime.uptime + "  ·  " + monitor.kernel; width: Math.min(222,implicitWidth) }
        }

        Rectangle {
            id: pad
            InkDepth { id: padDepth; z: 4; exposed: InkFx.clearDesk && !pad.creating; rounding: pad.radius; tint: desk.accent }
            transform: [
                Rotation { origin.x: pad.width/2; origin.y: pad.height/2; axis.x: 1; axis.z: 0; angle: padDepth.pitch },
                Rotation { origin.x: pad.width/2; origin.y: pad.height/2; axis.y: 1; axis.z: 0; angle: padDepth.yaw }
            ]
            y: 230; width: parent.width
            height: Math.min((music.active ? music.y : sink.y) - y - 16, 184 + replyBox.height + Math.max(52, desk.snapshot.tasks.length * 40 + desk.snapshot.tasks.filter(t => t.section).length * 42))
            Behavior on height { NumberAnimation { duration: Motion.glide; easing.type: Easing.OutQuart } }
            radius: 22; color: desk.ink
            readonly property int done: desk.snapshot.tasks.filter(t => t.done).length
            property string attachment: ""
            property string reply: ""
            property bool creating: false
            function choose(name) {
                if (!name.trim() || switcher.running || assistant.running || writer.running) return
                switcher.command = [desk.tasks, "--snapshot", creating ? "--create" : "--select", name.trim()]
                switcher.running = true
            }
            Process {
                id: switcher
                stdout: StdioCollector { onStreamFinished: desk.applySnapshot(text) }
                onExited: (code, status) => {
                    if (code === 0) {
                        pad.creating = false; newName.clear()
                    } else pad.reply = "Choose a unique name starting with a letter or number."
                }
            }
            function send() {
                if (!prompt.text.trim() || assistant.running || picker.running) return
                reply = ""
                assistant.command = desk.listCommand.concat(["--ask", prompt.text.trim(), attachment])
                assistant.running = true
            }
            Process {
                id: picker
                command: [desk.tasks, "--markdown"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        if (text.trim()) pad.attachment = JSON.parse(text)
                        else pad.reply = "Could not open file picker."
                    }
                }
            }
            Process {
                id: assistant
                stdout: StdioCollector {
                    onStreamFinished: {
                        try {
                            const result = JSON.parse(text)
                            pad.reply = result.message
                            if (result.ok) {
                                prompt.clear()
                                desk.taskError = false
                                desk.refresh()
                            }
                        } catch (error) { pad.reply = "Assistant unavailable. Please retry." }
                    }
                }
            }
            RowLayout {
                x: 14; y: 12; width: parent.width-28; spacing: 4
                enabled: !assistant.running && !picker.running && !switcher.running && !writer.running
                ListView {
                    id: tabs
                    visible: !pad.creating
                    Layout.fillWidth: true; Layout.preferredHeight: 32
                    clip: true; orientation: ListView.Horizontal; spacing: 5
                    boundsBehavior: Flickable.StopAtBounds
                    model: desk.snapshot.lists
                    WheelHandler {
                        onWheel: event => tabs.contentX = Math.max(0, Math.min(tabs.contentWidth-tabs.width, tabs.contentX-event.angleDelta.y))
                    }
                    delegate: Rectangle {
                        id: tab
                        required property string modelData
                        readonly property bool chosen: modelData === desk.snapshot.name
                        width: Math.min(188, tabText.implicitWidth+26); height: 32; radius: 16
                        color: chosen ? desk.accent : tabHit.containsMouse ? HudTokens.colSurfaceHigh : HudTokens.surfaceStep2
                        LabelText {
                            id: tabText; anchors.centerIn: parent; width: parent.width-26
                            text: tab.modelData; font.weight: Font.DemiBold; font.pixelSize: 13
                            color: tab.chosen ? HudTokens.colBackground : desk.paper
                        }
                        MouseArea {
                            id: tabHit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: desk.snapshot.name === tab.modelData ? desk.refresh() : pad.choose(tab.modelData)
                        }
                    }
                }
                TextField {
                    id: newName; visible: pad.creating; Layout.fillWidth: true
                    maximumLength: 48; color: desk.paper; placeholderTextColor: desk.soft
                    placeholderText: "List name · e.g. Final project"
                    background: Rectangle { radius: 12; color: HudTokens.surfaceStep3 }
                    onAccepted: pad.choose(text)
                    Keys.onEscapePressed: { pad.creating = false; clear() }
                }
                Glyph { visible: pad.creating; glyph: "check"; hint: "Create list"; lit: true; onClicked: pad.choose(newName.text) }
                Glyph {
                    glyph: pad.creating ? "close" : "add"; hint: pad.creating ? "Cancel" : "New list"
                    onClicked: {
                        pad.creating = !pad.creating; newName.clear(); pad.reply = ""
                        if (pad.creating) newName.forceActiveFocus()
                    }
                }
            }
            RowLayout {
                x: 20; y: 55; width: parent.width-34; spacing: 6
                LabelText {
                    text: "Open checklist"; font.pixelSize: 14; color: desk.accent
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(desk.listCommand) }
                }
                LabelText {
                    Layout.fillWidth: true; horizontalAlignment: Text.AlignRight
                    text: desk.snapshot.tasks.length + (desk.snapshot.tasks.length === 1 ? " task" : " tasks") + " · " + pad.done + " complete"
                    color: desk.soft; font.pixelSize: 12
                }
                Glyph { glyph: "edit"; hint: "Add a task"; lit: true; onClicked: desk.capture() }
            }
            ListView {
                id: todos
                anchors.fill: parent; anchors.margins: 14; anchors.topMargin: 98; anchors.bottomMargin: 85 + replyBox.height
                clip: true; spacing: 2; boundsBehavior: Flickable.StopAtBounds
                reuseItems: true
                cacheBuffer: 180
                model: desk.snapshot.tasks
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                delegate: Item {
                    id: task
                    required property var modelData
                    width: todos.width; height: 38 + chapter.height
                    LabelText {
                        id: chapter; x: 6; width: parent.width-16
                        text: task.modelData.section || ""; color: desk.accent; font.weight: Font.DemiBold
                        height: text ? 42 : 0; wrapMode: Text.Wrap; maximumLineCount: 2
                    }
                    Rectangle {
                    y: chapter.height; width: parent.width; height: 38; radius: 11
                    color: toggle.containsMouse ? "#11ffffff" : "transparent"
                    MaterialSymbol { x: 6; anchors.verticalCenter: parent.verticalCenter; iconSize: 20; color: task.modelData.done ? desk.accent : desk.soft; text: task.modelData.done ? "check_circle" : "radio_button_unchecked" }
                    LabelText {
                        id: taskTitle
                        x: 37; width: parent.width-82; anchors.verticalCenter: parent.verticalCenter
                        text: task.modelData.text; color: task.modelData.done ? HudTokens.colMuted : desk.paper
                        wrapMode: Text.Wrap; maximumLineCount: 2; height: 38
                        font.strikeout: task.modelData.done
                    }
                    MouseArea {
                        id: toggle; anchors.fill: parent; anchors.rightMargin: 42; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        ToolTip.visible: containsMouse && taskTitle.truncated
                        ToolTip.delay: 450
                        ToolTip.text: task.modelData.text
                        onClicked: desk.change("--toggle",task.modelData.line)
                    }
                    Glyph {
                        anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter
                        lit: desk.removing === task.modelData.line
                        glyph: lit ? "check" : "delete_outline"; hint: lit ? "Confirm removal" : "Remove task"
                        onClicked: {
                            if (lit) desk.change("--remove",task.modelData.line)
                            else { desk.removing = task.modelData.line; forgetRemove.restart() }
                        }
                    }
                    }
                }
            }
            LabelText {
                visible: !todos.count; x: (parent.width-width)/2; y: todos.y + (todos.height-height)/2; text: "Add your first task"; color: desk.soft
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: desk.capture() }
            }
            Flickable {
                id: replyBox
                x: 21; width: parent.width - 42
                contentWidth: width
                anchors.bottom: composer.top; anchors.bottomMargin: 6
                height: pad.reply ? Math.min(100, response.implicitHeight + 8) : 0
                contentHeight: response.implicitHeight + 8
                clip: true; boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                Text {
                    id: response
                    width: parent.width - 12; text: pad.reply; textFormat: Text.PlainText
                    wrapMode: Text.Wrap; color: desk.paper; font.pixelSize: 14
                    onTextChanged: replyBox.contentY = 0
                }
            }
            Rectangle {
                id: composer
                anchors.bottom: parent.bottom; anchors.bottomMargin: 35
                x: 14; width: parent.width-28; height: 42; radius: 14
                color: HudTokens.surfaceStep3
                border.color: prompt.activeFocus ? desk.accent : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.margins: 5; spacing: 4
                    Glyph {
                        glyph: pad.attachment ? "close" : "attach_file"
                        hint: pad.attachment ? "Detach " + pad.attachment : "Attach Markdown file"
                        enabled: !assistant.running && !picker.running
                        onClicked: {
                            pad.reply = ""
                            if (pad.attachment) pad.attachment = ""
                            else picker.running = true
                        }
                    }
                    TextField {
                        id: prompt
                        Layout.fillWidth: true; Layout.minimumWidth: 0
                        background: null; padding: 0; color: desk.paper; font.pixelSize: 14
                        placeholderText: assistant.running ? "Thinking…" : "Ask Qwen · Create tasks from this note"
                        placeholderTextColor: desk.soft; maximumLength: 1000
                        readOnly: assistant.running
                        onAccepted: pad.send()
                        Keys.onEscapePressed: { pad.reply = ""; focus = false }
                    }
                    Glyph {
                        glyph: "arrow_upward"; hint: "Ask Qwen"; lit: true
                        enabled: !!prompt.text.trim() && !assistant.running && !picker.running
                        onClicked: pad.send()
                    }
                }
            }
            LabelText {
                x: 21; width: parent.width - 42; anchors.bottom: parent.bottom; anchors.bottomMargin: 10
                text: assistant.running ? "Working locally · Qwen 2.5" : desk.taskError ? "Note changed · please retry" : desk.removing >= 0 ? "Click the checkmark to remove" : pad.attachment ? "Source · " + pad.attachment.split('/').pop() : "Source · " + desk.snapshot.name + "     /     Super + T for quick add"
                font.pixelSize: 12; color: desk.soft
            }
        }

        Loader {
            id: music
            visible: active
            anchors.bottom: sink.top; anchors.bottomMargin: 10; width: parent.width
            active: !!desk.player && (!!desk.player.isPlaying || !!desk.player.trackTitle)
            sourceComponent: Rectangle {
                implicitHeight: 193; radius: 22; color: desk.ink
                id: musicCard
                border.width: 1; border.color: HudTokens.edge
                InkDepth { id: musicDepth; z: 4; exposed: InkFx.clearDesk && !!desk.player?.isPlaying; rounding: musicCard.radius; tint: desk.accent; strength: 4; edgeLight: false }
                transform: [
                    Rotation { origin.x: musicCard.width/2; origin.y: musicCard.height/2; axis.x: 1; axis.z: 0; angle: musicDepth.pitch },
                    Rotation { origin.x: musicCard.width/2; origin.y: musicCard.height/2; axis.y: 1; axis.z: 0; angle: musicDepth.yaw }
                ]
                Loader {
                    anchors.fill: parent
                    active: visible && InkFx.clearDesk && InkFx.on('cards') && !!desk.player?.isPlaying
                    sourceComponent: InkEdge { tint: desk.accent }
                }
                ClippingRectangle {
                    x: 18; y: 16; width: 84; height: 84; radius: 15; color: HudTokens.surfaceStep3
                    MaterialSymbol { anchors.centerIn: parent; text: "music_note"; color: desk.accent; iconSize: 32 }
                    Image { id: inkCover; anchors.fill: parent; source: Appearance.coverSource; sourceSize: Qt.size(168,168); fillMode: Image.PreserveAspectCrop; asynchronous: true
                        transform: InkFlip { cover: inkCover; playing: !!desk.player?.isPlaying }
                    }
                }
                Column {
                    x: 120; y: 21; width: parent.width-140; spacing: 6
                    LabelText { width: parent.width; font.pixelSize: 18; font.weight: Font.DemiBold; text: desk.player?.trackTitle || "Now playing" }
                    LabelText { width: parent.width; text: desk.player?.trackArtist || ""; color: desk.accent }
                    LabelText { width: parent.width; font.pixelSize: 12; text: desk.player?.trackAlbum || ""; color: desk.soft }
                }
                MouseArea {
                    id: seek; x: 20; y: 105; height: 24; width: parent.width-40
                    enabled: !!desk.player?.canSeek && desk.player.length > 0
                    cursorShape: Qt.PointingHandCursor
                    onClicked: event => desk.player.position = Math.max(0,Math.min(1,event.x/width))*desk.player.length
                    Rectangle {
                        width: parent.width; height: 4; anchors.verticalCenter: parent.verticalCenter; radius: 2; color: HudTokens.colSurfaceHigh
                        Rectangle { height: 4; radius: 2; color: desk.accent; width: parent.width * MprisController.progress }
                    }
                }
                Row {
                    y: 137; anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
                    Glyph { glyph: "shuffle"; hint: "Shuffle"; enabled: MprisController.shuffleSupported; lit: MprisController.hasShuffle; onClicked: MprisController.setShuffle(!MprisController.hasShuffle) }
                    Glyph { glyph: "skip_previous"; hint: "Previous"; enabled: MprisController.canGoPrevious; onClicked: MprisController.previous() }
                    Glyph { glyph: MprisController.isPlaying ? "pause" : "play_arrow"; hint: "Play / pause"; enabled: MprisController.canTogglePlaying; lit: true; onClicked: MprisController.togglePlaying() }
                    Glyph { glyph: "skip_next"; hint: "Next"; enabled: MprisController.canGoNext; onClicked: MprisController.next() }
                    Glyph {
                        glyph: MprisController.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"; hint: "Repeat"
                        enabled: MprisController.loopSupported; lit: MprisController.loopState !== MprisLoopState.None
                        onClicked: MprisController.setLoopState(!lit ? MprisLoopState.Playlist : MprisController.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None)
                    }
                }
            }
        }
        Pill {
            id: sink; anchors.bottom: parent.bottom; glyph: "volume_up"
            label: (Audio.sink?.description || "Audio output") + "  ·  " + (Audio.sink?.audio?.muted ? "Muted" : Math.round((Audio.sink?.audio?.volume ?? 0)*100) + "%")
            onClicked: GlobalStates.volumePopupOpen = !GlobalStates.volumePopupOpen
        }
    }
    InkTelemetry {
        id: monitor
        anchors.right: parent.right; anchors.rightMargin: 48*desk.factor
        anchors.bottom: parent.bottom; anchors.bottomMargin: 50*desk.factor
        scale: desk.factor; transformOrigin: Item.BottomRight
    }
}
