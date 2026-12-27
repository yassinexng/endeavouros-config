import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.services

Scope {
    id: root
    readonly property var prefs: Config.options.windows
    readonly property color accent: prefs.followMusic ? HudTokens.accent : HudTokens.wallpaperAccent
    readonly property string rgb: accent.toString().slice(1)
    readonly property string borders: `hl.config({general={col={active_border="rgba(${rgb}ff)",inactive_border="rgba(${rgb}55)"}}})`
    readonly property string geometry: `hl.config({general={border_size=${prefs.borderWidth},gaps_in=${prefs.gapsIn},gaps_out=${prefs.gapsOut},resize_on_border=true,extend_border_grab_area=${prefs.borderGrab},resize_corner=0},decoration={rounding=${prefs.rounding}}})`
    readonly property real factor: prefs.animationSpeed === 'fast' ? 0.7 : prefs.animationSpeed === 'calm' ? 1.4 : 1
    readonly property string motion: `if inkWindowMotion then inkWindowMotion(${factor}) end; if inkUseWindowTheme then inkUseWindowTheme() end`
    readonly property string step: `inkResizeStep=${prefs.resizeStep}`
    readonly property var desired: Config.ready ? [borders, geometry, motion, step] : []
    property var sent: []

    onDesiredChanged: debounce.restart()
    Component.onCompleted: debounce.restart()
    Connections {
        target: HyprlandData
        function onConfigReloaded() {
            root.sent = [];
            debounce.restart();
        }
    }
    Timer {
        id: debounce
        interval: 200
        onTriggered: {
            if (push.running) { push.pending = true; return; }
            const delta = root.desired.filter((part, i) => part !== root.sent[i]);
            if (!delta.length) return;
            root.sent = root.desired;
            push.command = ['hyprctl', 'eval', delta.join('; ')];
            push.running = true;
        }
    }
    Process {
        id: push
        property bool pending: false
        onExited: code => {
            if (code !== 0) root.sent = [];
            if (pending) { pending = false; debounce.restart(); }
        }
    }
}
