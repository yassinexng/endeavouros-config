pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import "../../common/InkPlacement.js" as Placement

Scope {
    id: stage
    InkStageMotion { id: motion }
    readonly property alias timing: motion
    property bool prepared: false
    property bool closing: false
    readonly property real progress: flying ? (flightLoader.item?.progress ?? 0) : opened ? 1 : 0
    Timer { id: expire; interval: 520; onTriggered: if (stage.prepared) stage.closeStrip() }
    GlobalShortcut {
        name: 'inkPrepareStage'
        description: 'Prepare one frame for the Mod overview'
        onPressed: stage.prepare()
    }
    function prepare() {
        if (!canFly || prepared || flying || opened || chordGuard.running) return
        prepared = true
        overviewFlight = true
        waiting = true
        flying = true
        openStrip(false)
        expire.restart()
    }
    readonly property int current: Hyprland.focusedMonitor?.activeWorkspace?.id ?? -1
    // Motion policy gates the flight, not access to the workspace selector.
    readonly property bool available: Config.options.bar.missionControl && InkFx.flags.stage && current > 0 && GlobalStates.barOpen
        && GlobalStates.startupReady && !GlobalStates.screenLocked && !GlobalStates.sessionOpen
        && !GlobalStates.recording && Config.options.scene.mode !== 'Presentation'
        && !GlobalStates.overviewOpen && !GlobalStates.wallpaperSelectorOpen && !GlobalStates.regionSelectorOpen
        && Config.barScreens().some(s => s.name === Hyprland.focusedMonitor?.name)
        && !GlobalStates.overlayOpen && !GlobalStates.sidebarRightOpen && !GlobalStates.sidebarLeftOpen
        && !GlobalStates.mediaControlsOpen && !GlobalStates.mediaPopupOpen && !GlobalStates.volumePopupOpen
        && !GlobalStates.wifiPopupOpen && !GlobalStates.bluetoothPopupOpen && !GlobalStates.calendarPopupOpen
        && !GlobalStates.notificationPopupOpen && !GlobalStates.batteryPopupOpen && !GlobalStates.oskOpen
        && !GlobalStates.screenTranslatorOpen && !GlobalStates.lyricsPanelOpen
        && !Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name
        && !HyprlandData.windowList.some(w => w.workspace?.id === current && w.fullscreen)
    readonly property int limit: 10
    property int previous: -1
    property int selection: -1
    property bool initialized: false
    Component.onCompleted: { previous = current; initialized = true }
    property bool opened: false
    property int page: 0
    property var groups: []
    function readyCount() {
        if (!opened || !shelf.item) return 0
        let count = 0
        for (let i=0;i<shelf.item.cards.count;i++) if (shelf.item.cards.itemAt(i)?.captured) count++
        return count
    }
    readonly property int pages: Math.max(1,Math.ceil(groups.length/limit))
    readonly property var shown: groups.slice(page*limit,(page+1)*limit)
    property bool flying: false
    property bool waiting: false
    property bool overviewFlight: false
    property int frames: 0
    property int misses: 0
    readonly property bool canFly: available && InkFx.flags.flight && (flying || !GlobalStates.capturing)
        && !GlobalStates.osdVolumeOpen && !GlobalStates.osdBrightnessOpen
    onAvailableChanged: if (!available) closeStrip()
    onCanFlyChanged: if (!canFly && flying) closeStrip()
    function cancelFlight() {
        watchdog.stop(); expire.stop(); prepared = false; closing = false
        waiting = false; flying = false; overviewFlight = false
    }
    function dispatchFocus(id) {
        if (Number.isInteger(id) && id > 0)
            Quickshell.execDetached(['hyprctl','dispatch',`hl.dsp.focus({workspace=${id}})`])
    }
    Timer {
        id: handoff
        property int origin: -1
        property int destination: -1
        interval: 65
        onTriggered: if (stage.current === origin && !stage.opened && !GlobalStates.screenLocked) stage.dispatchFocus(destination)
    }
    function navigate(id) {
        handoff.stop()
        if (id === current) { dismissOverview(); return }
        if (opened || flying) {
            handoff.origin = current; handoff.destination = id
            closeStrip()
            handoff.restart()
            return
        }
        dispatchFocus(id)
    }
    Timer { id: watchdog; interval: 240; onTriggered: stage.endFlight() }
    function endFlight() {
        if (waiting && available && overviewFlight && opened) {
            // Keep the keyboard selection intact when the image times out.
            // The flight stays, without its picture, so the cards still move in and out.
            watchdog.stop(); misses++; waiting = false
            if (flightLoader.item) { flightLoader.item.abandoned = true; flightLoader.item.moveTo(1) }
            else flying = false
        } else closeStrip()
    }
    LazyLoader {
        id: flightLoader
        active: stage.flying && stage.canFly
        component: InkStageFlight {
            timing: motion
            interactive: stage.opened && !stage.closing
            onDismissRequested: stage.dismissOverview()
            onCaptured: {
                stage.frames++; stage.waiting = false
                watchdog.stop()
                if (stage.opened && !stage.closing) flightLoader.item.moveTo(1)
            }
            onFinished: stage.endFlight()
        }
    }
    onCurrentChanged: {
        if (!initialized || current <= 0 || current === previous) return
        if (opened && overviewFlight && !closing) {
            handoff.origin = previous; handoff.destination = current
            handoff.restart()
        } else if (handoff.running && current !== handoff.origin && current !== handoff.destination) handoff.stop()
        previous = current
        if (opened || flying) closeStrip()
        chordGuard.restart()
    }
    Timer { id: chordGuard; interval: 160 }
    function collect() {
        const list = HyprlandData.windowList.filter(w => w.mapped && !w.hidden && !w.pinned
            && w.workspace?.id > 0 && w.monitor === Hyprland.focusedMonitor?.id)
        const result = []
        const rank = w => w.focusHistoryID >= 0 ? w.focusHistoryID : 99999
        for (const win of list.sort((a,b) => rank(a)-rank(b))) {
            let group = result.find(g => g.id === win.workspace.id)
            if (!group) {
                group = {id:win.workspace.id, count:0, windows:[], area:0}
                result.push(group)
            }
            group.count++
            const app = win.class || win.initialClass || 'Window'
            const area = (win.size?.[0] ?? 1)*(win.size?.[1] ?? 1)
            group.windows.push({address:win.address,app:app})
            if (!group.address || area > group.area) {
                group.area = area
                group.address = win.address
                group.app = app
            }
        }
        if (!result.some(g => g.id === current)) result.push({id:current,address:'',app:'Desktop',count:0})
        return result.sort((a,b) => a.id-b.id)
    }
    function openStrip(switching) {
        if (!available) return
        const fresh = collect()
        // Keep already captured textures during rapid workspace changes.
        if (fresh.length !== groups.length || fresh.some((g,i) => g.address !== groups[i].address || g.count !== groups[i].count || g.id !== groups[i].id)) groups = fresh
        selection = Math.max(0,groups.findIndex(g => g.id === current))
        page = Placement.pageFor(selection, limit)
        opened = !prepared
        hideSoon.interval = switching ? 650 : 3600
        if (!shelf.item?.inside && (switching || !overviewFlight)) hideSoon.restart()
    }
    function closeStrip() {
        cancelFlight()
        hideSoon.stop()
        opened = false
        groups = []; page = 0
    }
    function dismissOverview() {
        if (overviewFlight && flightLoader.item && !closing && progress > 0) {
            hideSoon.stop()
            closing = true
            flightLoader.item.moveTo(0)
        } else closeStrip()
    }
    function showOverview() {
        if (closing && flightLoader.item) {
            closing = false
            flightLoader.item.moveTo(1)
            return
        }
        if (opened) { dismissOverview(); return }
        if (!canFly) { overviewFlight = true; openStrip(false); return }
        if (!prepared) prepare()
        if (!prepared) return
        expire.stop(); prepared = false; opened = true
        // Travel starts with the captured frame, never ahead of it.
        if (waiting) watchdog.restart()
        else if (flightLoader.item) flightLoader.item.moveTo(1)
        else Qt.callLater(() => { if (opened && !closing) flightLoader.item?.moveTo(1) })
    }
    function toggleStrip() { if (opened) closeStrip(); else openStrip(false) }
    function focusWindow(address, workspaceId) {
        const win = HyprlandData.windowByAddress[address]
        if (!opened || !win?.mapped || win.hidden || win.workspace?.id !== workspaceId) return
        const client = ToplevelManager.toplevels.values.find(t => `0x${t.HyprlandToplevel?.address}` === address)
        if (!client) return
        closeStrip()
        client.activate()
    }
    function moveSelection(delta) {
        if (!opened || !groups.length) return
        selection = (selection + delta + groups.length) % groups.length
        page = Placement.pageFor(selection, limit)
    }
    function changePage(index) {
        if (pages < 2) return
        page = (index+pages)%pages
        selection = page*limit
    }
    function handleKey(key, modifiers = 0) {
        if (!opened) return false
        if (modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.ShiftModifier)) return false
        const digit = key >= Qt.Key_0 && key <= Qt.Key_9
        if ((modifiers & Qt.MetaModifier) && !digit) return false
        if (digit) {
            chordGuard.restart()
            navigate(key === Qt.Key_0 ? 10 : key - Qt.Key_0)
        }
        else if (key === Qt.Key_Up || key === Qt.Key_Left) moveSelection(-1)
        else if (key === Qt.Key_Down || key === Qt.Key_Right) moveSelection(1)
        else if (key === Qt.Key_Escape) dismissOverview()
        else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            if (groups[selection]) selectGroup(groups[selection])
        } else return false
        return true
    }
    function selectGroup(group) {
        const id = group.id
        if (!available || !Number.isInteger(id) || id <= 0) return
        if (id === current) { dismissOverview(); return }
        const present = HyprlandData.windowList.some(w => w.mapped && !w.hidden && w.workspace?.id === id)
        if (present) navigate(id); else closeStrip()
    }
    Timer { id: hideSoon; interval: 360; onTriggered: stage.dismissOverview() }
    IpcHandler {
        target: 'inkStage'
        function prepare(): void { stage.prepare() }
        function open(): void { stage.openStrip(false) }
        function close(): void { stage.closeStrip() }
        function toggle(): void { stage.toggleStrip() }
        function modTap(): void {
            if (chordGuard.running) return
            stage.showOverview()
        }
        function next(): void { if (stage.opened) stage.changePage(stage.page+1) }
        function status(): string { return JSON.stringify({available:stage.available,open:stage.opened,current:stage.current,selected:stage.groups[stage.selection]?.id ?? -1,keyboard:shelf.item?.keyboardReady ?? false,groups:stage.groups.length,page:stage.page,shown:stage.shown.length,ready:stage.readyCount(),flying:stage.flying,frames:stage.frames,misses:stage.misses,prepared:stage.prepared,progress:stage.progress}) }
    }
    LazyLoader {
        id: shelf
        active: stage.available && (stage.opened || stage.prepared)
        component: PanelWindow {
            id: strip
            property alias cards: previews
            property int expanded: -1
            property int pending: -1
            function enterCard(index) {
                leave.stop(); expand.stop()
                pending = index
                if (stage.shown[index]?.count > 1) expand.restart()
                else expanded = -1
            }
            Timer { id: expand; interval: 125; onTriggered: strip.expanded = strip.pending }
            Timer { id: leave; interval: 220; onTriggered: strip.expanded = -1 }
            Connections {
                target: stage
                function onSelectionChanged() { expand.stop(); strip.expanded = -1 }
                function onPageChanged() { expand.stop(); strip.expanded = -1 }
            }
            LazyLoader {
                active: strip.expanded >= 0 && !!stage.shown[strip.expanded] && stage.opened
                component: InkStageWindows {
                    group: stage.shown[strip.expanded] ?? ({windows:[],id:-1})
                    dock: strip.dock
                    inset: strip.dock.gap + (strip.across ? strip.implicitHeight : strip.implicitWidth) - 2
                    center: strip.across ? (dock.width-strip.implicitWidth)/2 + 6 + (strip.expanded+.5)*strip.layout.step
                                         : (dock.height-strip.implicitHeight)/2 + 8 + (strip.expanded+.5)*strip.layout.step
                    onPointerInsideChanged: {
                        if (pointerInside) { leave.stop(); hideSoon.stop() }
                        else leave.restart()
                    }
                    onChosen: address => stage.focusWindow(address,group.id)
                }
            }
            WlrLayershell.namespace: 'ink-stage-strip'
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: stage.opened && stage.overviewFlight && !stage.closing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: Region { item: stripHit }
            Item { id: stripHit; width: stage.opened && !stage.closing ? parent.width : 0; height: parent.height }
            Binding { target: strip.contentItem; property: 'opacity'; value: stage.prepared ? 0 : 1 }
            readonly property bool keyboardReady: keyTarget.activeFocus
            Item {
                id: keyTarget
                anchors.fill: parent
                focus: true
                Connections {
                    target: stage
                    function onOpenedChanged() { if (stage.opened) keyTarget.forceActiveFocus() }
                }
                Keys.onPressed: event => {
                    event.accepted = stage.handleKey(event.key, event.modifiers)
                }
            }
            exclusiveZone: 0
            readonly property var dock: HudTokens.placement(screen)
            readonly property bool across: dock.horizontal
            readonly property var layout: Placement.stripLayout(dock, stage.shown.length, stage.pages, flightLoader.item?.gutter ?? 260)
            anchors { left: strip.dock.dx > 0; right: strip.dock.dx < 0; top: strip.dock.dy > 0; bottom: strip.dock.dy < 0 }
            margins {
                left: strip.dock.dx > 0 ? strip.dock.gap : 0
                right: strip.dock.dx < 0 ? strip.dock.gap : 0
                top: strip.dock.dy > 0 ? strip.dock.gap : 0
                bottom: strip.dock.dy < 0 ? strip.dock.gap : 0
            }
            color: 'transparent'
            readonly property bool inside: hover.hovered
            readonly property int activeIndex: stage.selection-stage.page*stage.limit
            implicitWidth: layout.width
            implicitHeight: layout.height
            HoverHandler {
                id: hover
                onHoveredChanged: {
                    if (hovered) hideSoon.stop()
                    else if (!stage.overviewFlight) { hideSoon.interval=360; hideSoon.restart() }
                }
            }
            WheelHandler {
                onWheel: event => {
                    if (event.angleDelta.y) stage.changePage(stage.page-Math.sign(event.angleDelta.y))
                }
            }
            MouseArea { anchors.fill: parent; onClicked: stage.dismissOverview() }
            Rectangle {
                anchors.fill: parent
                // Keep the workspace labels legible over unfrozen or timed-out captures.
                visible: !stage.overviewFlight || !stage.flying || !flightLoader.item?.frozen
                opacity: stage.overviewFlight ? Math.min(1, stage.progress * 2) : 1
                color: HudTokens.colBackground
                radius: HudTokens.radiusLarge
                border.color: HudTokens.edge
            }
            Rectangle {
                id: marker
                visible: strip.activeIndex >= 0
                width: strip.across ? strip.layout.step*.42 : 3
                height: strip.across ? 3 : strip.layout.step*.42
                radius: 1.5
                color: HudTokens.accent
                property real row: Math.max(0,strip.activeIndex)
                x: strip.across ? 6 + (row+.5)*strip.layout.step-width/2 : strip.dock.dx > 0 ? 4 : parent.width-7
                y: strip.across ? (strip.dock.dy > 0 ? 4 : 8 + strip.layout.scale*148) : 8 + (row+.5)*strip.layout.step-height/2
                Behavior on row { NumberAnimation { duration: 65; easing.type: Easing.OutCubic } }
            }
            Item {
                x: 6
                y: 8
                Repeater {
                    id: previews
                    model: stage.shown
                    delegate: InkStageCard {
                        required property var modelData
                        required property int index
                        position: index
                        dock: strip.dock
                        leftSide: strip.dock.dx >= 0
                        x: strip.across ? index*strip.layout.step : 0
                        y: strip.across ? 0 : index*strip.layout.step
                        transformOrigin: Item.TopLeft
                        scale: strip.layout.scale
                        selected: index === strip.activeIndex
                        departing: false
                        direction: 0
                        entry: stage.progress
                        previewEnabled: selected || departing || containsMouse || index < (InkFx.battery ? 4 : 6)
                        group: modelData
                        onEntered: strip.enterCard(index)
                        onExited: { expand.stop(); leave.restart() }
                        onChosen: stage.selectGroup(group)
                    }
                }
            }
            Text {
                visible: !stage.groups.length
                anchors.centerIn: parent; color: HudTokens.colTextHigh; font.pixelSize: 13
                text: 'No other workspaces'
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                spacing: 6; visible: stage.pages > 1
                Repeater {
                    model: stage.pages
                    delegate: Rectangle {
                        required property int index
                        width: index === stage.page ? 16 : 6; height: 6; radius: 3
                        color: index === stage.page ? HudTokens.accent : HudTokens.colDim
                        TapHandler { onTapped: stage.changePage(parent.index) }
                    }
                }
            }
        }
    }
}
