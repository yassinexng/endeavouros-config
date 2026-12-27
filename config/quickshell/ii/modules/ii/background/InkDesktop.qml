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
import "../verticalBar/popups" as Panels

Item {
    id: desk
    readonly property var snapshot: Todo.snapshot
    readonly property var dock: HudTokens.placement(desk.QsWindow.window?.screen ?? desk)
    readonly property real factor: Math.max(.01, Math.min(1.18, dock.width / 1640, dock.height / 1030))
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
        x: desk.dock.x + (desk.dock.dx < 0 ? desk.dock.width-(width+68)*desk.factor : 68*desk.factor)
        y: desk.dock.y + 68*desk.factor
        width: 448; height: desk.dock.height/desk.factor-118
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
            InkDepth { id: padDepth; z: 4; exposed: InkFx.clearDesk && !entry.activeFocus && !pad.creating && !composer.activeFocus; rounding: pad.radius; tint: desk.accent }
            transform: [
                Rotation { origin.x: pad.width/2; origin.y: pad.height/2; axis.x: 1; axis.z: 0; angle: padDepth.pitch },
                Rotation { origin.x: pad.width/2; origin.y: pad.height/2; axis.y: 1; axis.z: 0; angle: padDepth.yaw }
            ]
            y: 230; width: parent.width
            readonly property int rowsHeight: Todo.list.reduce((h, t) => h + (t.section ? 82 : 40), 0)
            height: Math.min((music.active ? music.y : sink.y) - y - 16, 120 + footer.height + Math.max(40, rowsHeight))
            Behavior on height { NumberAnimation { duration: Motion.glide; easing.type: Easing.OutQuart } }
            radius: 22; color: desk.ink
            property bool creating: false
            property bool createPending: false
            property bool createFailed: false
            property string attachment: ""
            property string reply: ""
            readonly property var listCommand: [Quickshell.env("HOME") + "/.local/bin/ink-tasks", "--use", desk.snapshot.name]
            function createList() {
                if (createPending || !newName.text.trim()) return
                createPending = true
                createFailed = false
                Todo.request("create", 0, "", newName.text.trim())
            }
            function ask() {
                if (!prompt.text.trim() || assistant.running || picker.running) return
                reply = ""
                assistant.command = listCommand.concat(["--ask", prompt.text.trim(), attachment])
                assistant.running = true
            }
            Connections {
                target: Todo
                function onCreateFinished(succeeded) {
                    if (!pad.createPending) return
                    pad.createPending = false
                    pad.createFailed = !succeeded
                    if (succeeded) pad.creating = false
                }
            }
            Process {
                id: picker
                command: pad.listCommand.concat(["--markdown"])
                stdout: StdioCollector {
                    onStreamFinished: {
                        try { pad.attachment = JSON.parse(text) }
                        catch (error) { pad.reply = "Could not open file picker." }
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
                            if (result.ok) prompt.clear()
                        } catch (error) {
                            pad.reply = "Assistant unavailable. Please retry."
                        }
                        Todo.refresh()
                    }
                }
            }
            RowLayout {
                x: 14; y: 12; width: parent.width-28; spacing: 4
                ListView {
                    id: tabs
                    visible: !pad.creating
                    Layout.preferredWidth: contentWidth; Layout.minimumWidth: 0
                    Layout.maximumWidth: 368; Layout.preferredHeight: 32
                    clip: true; orientation: ListView.Horizontal; spacing: 5
                    boundsBehavior: Flickable.StopAtBounds
                    model: desk.snapshot.lists
                    currentIndex: desk.snapshot.lists.indexOf(desk.snapshot.name)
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
                            onClicked: Todo.request('select', 0, '', tab.modelData)
                        }
                    }
                }
                TextField {
                    id: newName
                    visible: pad.creating; Layout.fillWidth: true
                    readOnly: pad.createPending
                    placeholderText: "New list name"
                    color: desk.paper; placeholderTextColor: desk.soft
                    background: Rectangle { radius: 12; color: HudTokens.surfaceStep3 }
                    onAccepted: pad.createList()
                    Keys.onEscapePressed: if (!pad.createPending) pad.creating = false
                }
                Glyph {
                    visible: pad.creating; enabled: !pad.createPending && !!newName.text.trim()
                    glyph: "check"; hint: "Create list"; onClicked: pad.createList()
                }
                Glyph {
                    enabled: !pad.createPending
                    glyph: pad.creating ? "close" : "add"
                    hint: pad.creating ? "Cancel" : "New list"
                    onClicked: {
                        pad.creating = !pad.creating
                        pad.createFailed = false
                        newName.clear()
                        if (pad.creating) newName.forceActiveFocus()
                    }
                }
                Item { visible: !pad.creating; Layout.fillWidth: true }
            }
            RowLayout {
                x: 16; y: 56; width: parent.width - 32
                TextField {
                    id: entry
                    Layout.fillWidth: true
                    placeholderText: 'Add a task'
                    color: desk.paper; placeholderTextColor: desk.soft
                    background: Rectangle {
                        radius: 12; color: HudTokens.surfaceStep3
                        border.width: entry.activeFocus ? 1 : 0; border.color: desk.accent
                    }
                    onAccepted: { Todo.addTask(text); clear(); forceActiveFocus() }
                    Keys.onEscapePressed: clear()
                }
                Button { visible: !!Todo.removed; text: 'Undo'; onClicked: Todo.undo() }
                Button { visible: Todo.failed; text: 'Save failed · Reload'; onClicked: { Todo.failed = false; Todo.refresh() } }
            }
            ListView {
                id: todos
                anchors.left: parent.left; anchors.right: parent.right; anchors.margins: 14
                y: 98; height: Math.max(0, footer.y - y - 8)
                clip: true; spacing: 2; boundsBehavior: Flickable.StopAtBounds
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
                    color: toggle.hovered ? "#11ffffff" : "transparent"
                    MaterialSymbol { x: 6; anchors.verticalCenter: parent.verticalCenter; iconSize: 20; color: task.modelData.done ? desk.accent : desk.soft; text: task.modelData.done ? "check_circle" : "radio_button_unchecked" }
                    LabelText {
                        id: taskTitle
                        x: 37; width: parent.width-82; anchors.verticalCenter: parent.verticalCenter
                        visible: !editor.visible
                        text: task.modelData.content; color: task.modelData.done ? HudTokens.colMuted : desk.paper
                        wrapMode: Text.Wrap; maximumLineCount: 2; height: 38
                        font.strikeout: task.modelData.done
                    }
                    Item {
                        anchors.fill: parent; anchors.rightMargin: 42; visible: !editor.visible
                        HoverHandler { id: toggle; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            exclusiveSignals: TapHandler.SingleTap | TapHandler.DoubleTap
                            onSingleTapped: Todo.request('toggle', task.modelData.line)
                            onDoubleTapped: {
                                editor.text = task.modelData.content
                                editor.visible = true
                                editor.forceActiveFocus()
                                editor.selectAll()
                            }
                        }
                    }
                    TextField {
                        id: editor
                        visible: false; x: 36; width: parent.width - 80
                        color: desk.paper
                        background: Rectangle { radius: 12; color: HudTokens.surfaceStep3 }
                        onAccepted: {
                            if (!text.trim()) return
                            Todo.request('edit', task.modelData.line, text.trim())
                            visible = false
                        }
                        Keys.onEscapePressed: visible = false
                        onActiveFocusChanged: if (!activeFocus) visible = false
                    }
                    Glyph {
                        anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter
                        glyph: 'delete_outline'; hint: 'Remove task'
                        onClicked: Todo.request('remove', task.modelData.line)
                    }
                    }
                }
            }
            ColumnLayout {
                id: footer
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                anchors.margins: 14; spacing: 4
                LabelText {
                    Layout.fillWidth: true; visible: pad.creating && pad.createFailed
                    text: "Could not create list. Try a short, unique name."
                    color: desk.soft
                }
                ScrollView {
                    visible: !!pad.reply; Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(96, response.implicitHeight)
                    contentWidth: availableWidth; clip: true
                    LabelText {
                        id: response
                        width: parent.width; text: pad.reply; wrapMode: Text.Wrap
                        elide: Text.ElideNone
                    }
                }
                FocusScope {
                    id: composer
                    Layout.fillWidth: true; implicitHeight: controls.implicitHeight
                    RowLayout {
                        id: controls
                        anchors.fill: parent; spacing: 4
                        Glyph {
                            visible: composer.activeFocus
                            enabled: !assistant.running && !picker.running
                            glyph: pad.attachment ? "close" : "attach_file"
                            hint: pad.attachment ? "Detach " + pad.attachment.split('/').pop() : "Attach Markdown file"
                            onClicked: {
                                prompt.forceActiveFocus()
                                if (pad.attachment) pad.attachment = ""
                                else picker.running = true
                            }
                        }
                        TextField {
                            id: prompt
                            Layout.fillWidth: true; Layout.minimumWidth: 0
                            placeholderText: assistant.running ? "Thinking…" : "Ask AI"
                            color: desk.paper; placeholderTextColor: desk.soft
                            maximumLength: 1000; readOnly: assistant.running
                            background: Rectangle {
                                radius: 12; color: composer.activeFocus ? HudTokens.surfaceStep3 : "transparent"
                            }
                            onAccepted: pad.ask()
                            Keys.onEscapePressed: { pad.reply = ""; composer.focus = false }
                        }
                        Glyph {
                            visible: composer.activeFocus
                            enabled: !!prompt.text.trim() && !assistant.running && !picker.running
                            glyph: "arrow_upward"; hint: "Ask AI"; onClicked: pad.ask()
                        }
                    }
                }
            }
        }

        Loader {
            id: music
            property bool expanded: false
            property bool pinned: false
            property bool lyrics: false
            function fold() { expanded = false; lyrics = false; pinned = false }
            onActiveChanged: if (!active) fold()
            Connections {
                target: desk.player
                function onTrackTitleChanged() { if (!music.pinned) music.fold() }
            }
            visible: active
            anchors.bottom: sink.top; anchors.bottomMargin: 10; width: parent.width
            active: !!desk.player && (!!desk.player.isPlaying || !!desk.player.trackTitle)
            sourceComponent: Rectangle {
                implicitHeight: music.expanded ? Math.min(448, sink.y - pad.y - 228) : 193
                Behavior on implicitHeight { NumberAnimation { duration: Motion.glide; easing.type: Easing.OutCubic } }
                radius: HudTokens.radiusLarge; color: desk.ink
                id: musicCard
                readonly property real extra: Math.max(0, height - 193)
                readonly property bool showPage: music.expanded && extra > 140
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
                    width: music.lyrics ? 84 : 84 + musicCard.extra * .58
                    height: width; x: 18 + (width - 84) * .62; y: 16
                    radius: HudTokens.radiusLarge; color: HudTokens.surfaceStep3
                    MaterialSymbol { anchors.centerIn: parent; text: "music_note"; color: desk.accent; iconSize: 32 }
                    Image { id: inkCover; anchors.fill: parent; source: desk.player?.trackArtUrl ?? ""; sourceSize: music.expanded ? Qt.size(512,512) : Qt.size(168,168); fillMode: Image.PreserveAspectCrop; asynchronous: true
                        transform: InkFlip { cover: inkCover; playing: !!desk.player?.isPlaying }
                    }
                    TapHandler { onTapped: music.expanded ? music.fold() : music.expanded = true }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
                Glyph {
                    x: parent.width - 48; y: 16
                    glyph: music.expanded ? 'unfold_less' : 'unfold_more'
                    hint: music.expanded ? 'Collapse player' : 'Expand player'
                    onClicked: { if (music.expanded) music.fold(); else music.expanded = true }
                }
                Column {
                    visible: musicCard.showPage; x: parent.width - 48; y: 56; spacing: 8
                    Glyph { glyph: 'push_pin'; hint: 'Keep expanded on track change'; lit: music.pinned; onClicked: music.pinned = !music.pinned }
                    Glyph { glyph: 'lyrics'; hint: 'Lyrics'; lit: music.lyrics; visible: Effects.lyricsPanel; onClicked: music.lyrics = !music.lyrics }
                    Glyph {
                        glyph: 'devices'; hint: 'Next player'; visible: MprisController.players.length > 1
                        onClicked: {
                            const p = MprisController.players
                            MprisController.setActivePlayer(p[(p.indexOf(desk.player)+1) % p.length])
                        }
                    }
                }
                Loader {
                    x: 112; y: 16; width: parent.width - 172; height: musicCard.extra - 12
                    active: musicCard.showPage && music.lyrics && !GlobalStates.screenLocked && !GlobalStates.fullscreen
                    sourceComponent: Panels.LyricsPanel { onDismissRequested: music.lyrics = false }
                }
                Column {
                    x: 120 - Math.min(100, musicCard.extra); y: 21 + musicCard.extra
                    width: parent.width - x - 56; spacing: 6
                    LabelText { width: parent.width; font.pixelSize: 18; font.weight: Font.DemiBold; text: desk.player?.trackTitle || "Now playing" }
                    LabelText { width: parent.width; text: desk.player?.trackArtist || ""; color: desk.accent }
                    LabelText { width: parent.width; font.pixelSize: 12; text: desk.player?.trackAlbum || ""; color: desk.soft }
                }
                MouseArea {
                    id: seek; x: 20; y: parent.height - 88; height: 24; width: parent.width-40
                    enabled: !!desk.player?.canSeek && desk.player.length > 0
                    cursorShape: Qt.PointingHandCursor
                    onClicked: event => desk.player.position = Math.max(0,Math.min(1,event.x/width))*desk.player.length
                    Rectangle {
                        width: parent.width; height: 4; anchors.verticalCenter: parent.verticalCenter; radius: 2; color: HudTokens.colSurfaceHigh
                        Rectangle { height: 4; radius: 2; color: desk.accent; width: parent.width * MprisController.progress }
                    }
                }
                Row {
                    y: parent.height - 56; anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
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
        visible: !GlobalStates.economize && !GlobalStates.conceal
        anchors.right: desk.dock.dx < 0 ? undefined : parent.right
        anchors.left: desk.dock.dx < 0 ? parent.left : undefined
        anchors.rightMargin: 48*desk.factor; anchors.leftMargin: 48*desk.factor
        anchors.bottom: parent.bottom; anchors.bottomMargin: 50*desk.factor + (desk.dock.dy < 0 ? desk.dock.zone : 0)
        scale: desk.factor; transformOrigin: desk.dock.dx < 0 ? Item.BottomLeft : Item.BottomRight
    }
}
