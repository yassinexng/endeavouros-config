import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.modules.common

Scope {
    id: motion
    property int openMs: 260
    property int closeMs: 200
    property int switchMs: 220
    property int pending: 220
    property string lastError: ''
    readonly property bool horizontal: Config.ready && Config.options.bar.vertical && HudTokens.placement(Hyprland.focusedMonitor).horizontal
    property bool queued: false
    function refresh() {
        if (!Config.ready || !Quickshell.env('HYPRLAND_INSTANCE_SIGNATURE')) return
        if (applySwitch.running) { queued = true; return }
        tune(openMs, closeMs, pending)
    }
    Component.onCompleted: Qt.callLater(refresh)
    onHorizontalChanged: Qt.callLater(refresh)
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === 'configreloaded') Qt.callLater(motion.refresh) }
    }
    readonly property var curve: [0.25, 0.8, 0.25, 1, 1, 1]
    function describe(): string {
        return JSON.stringify({horizontal,open:openMs,close:closeMs,switchMs:switchMs,pending:applySwitch.running,error:lastError})
    }
    function tune(enter: int, exitMs: int, travel: int): string {
        if (applySwitch.running) return 'Change in progress'
        if (![enter,exitMs,travel].every(n => Number.isInteger(n) && n >= 50 && n <= 1000)) return 'Use milliseconds from 50 to 1000'
        openMs = enter
        closeMs = exitMs
        pending = travel
        lastError = ''
        const style = horizontal ? 'slidefade' : 'slidefadevert'
        applySwitch.command = ['hyprctl','eval',`hl.animation({leaf="workspaces",enabled=true,speed=${travel/100},bezier="inkStageArrival",style="${style} 9%"})`]
        applySwitch.running = true
        return describe()
    }
    Process {
        id: applySwitch
        onExited: code => {
            if (code === 0) motion.switchMs = motion.pending
            else motion.lastError = 'Hyprland rejected switch duration'
            if (motion.queued) { motion.queued = false; Qt.callLater(motion.refresh) }
        }
    }
    IpcHandler {
        target: 'inkMotion'
        function status(): string { return motion.describe() }
        function set(openMs: int, closeMs: int, switchMs: int): string { return motion.tune(openMs,closeMs,switchMs) }
        function reset(): string { return motion.tune(260,200,220) }
    }
}
