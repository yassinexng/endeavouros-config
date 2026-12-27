pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common

Singleton {
    id: fx
    property bool master: true
    readonly property var names: ['birds','stars','weather','album','ring','cards','globe','workspace','mountains','stage','flight']
    property var flags: ({birds:true, stars:true, weather:true, album:true, cards:true, globe:true, workspace:false, mountains:false, stage:true, flight:true, ring:false})
    readonly property bool battery: !Battery.isPluggedIn
    readonly property bool allowed: master && safe
    readonly property bool safe: previewSafe && !GlobalStates.overviewOpen && !GlobalStates.searchOpen
    readonly property bool previewSafe: GlobalStates.startupReady && !Effects.reduceMotion
        && Battery.available && Battery.percentage >= 0.30 && !GlobalStates.screenLocked
        && !GlobalStates.gamelayerActive && !GlobalStates.fullscreen && !GlobalStates.recording
        && !GlobalStates.sessionOpen
        && !GlobalStates.regionSelectorOpen && !GlobalStates.wallpaperSelectorOpen
        && Quickshell.screens.length === 1 && !idle.isIdle
    readonly property bool clearDesk: allowed && Hyprland.focusedMonitor?.activeWorkspace?.toplevels.values.length === 0
        && HyprlandData.activeWorkspace?.id === Hyprland.focusedMonitor?.activeWorkspace?.id
        && HyprlandData.activeWorkspace?.windows === 0
        && !Hyprland.toplevels.values.some(w => w.wayland?.fullscreen || w.lastIpcObject?.pinned)
        && !GlobalStates.osdBrightnessOpen && !GlobalStates.osdVolumeOpen && !GlobalStates.lyricsPanelOpen
        && (Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.id === 0
            || Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.address === '') && !GlobalStates.overlayOpen
        && !GlobalStates.sidebarLeftOpen && !GlobalStates.sidebarRightOpen && !GlobalStates.mediaControlsOpen
        && !GlobalStates.mediaPopupOpen && !GlobalStates.notificationPopupOpen && !GlobalStates.calendarPopupOpen
        && !GlobalStates.volumePopupOpen && !GlobalStates.wifiPopupOpen && !GlobalStates.batteryPopupOpen
        && !GlobalStates.bluetoothPopupOpen && !GlobalStates.oskOpen
    IdleMonitor { id: idle; enabled: fx.master || GlobalStates.mediaControlsOpen; timeout: 30; respectInhibitors: false }
    function on(name: string): bool { return allowed && flags[name] === true }
    function load() {}
    IpcHandler {
        target: "inkFx"
        function adapterPalette(): string {
            return JSON.stringify({background: HudTokens.roleBackground.toString(),
                surface: HudTokens.roleFloating.toString(), text: HudTokens.roleText.toString(),
                accent: HudTokens.accent.toString(), focus: HudTokens.roleFocus.toString(),
                muted: HudTokens.roleMuted.toString(), radius: HudTokens.radiusMedium,
                gapIn: HudTokens.gapsIn, gapOut: HudTokens.gapsOut})
        }
        function palette(): string {
            return JSON.stringify({mode: HudTokens.themeMode, dominant: HudTokens.dominant.toString(), wall: HudTokens.wallTint.toString(), music: HudTokens.musicActive, sync: HudTokens.albumSync, album: HudTokens.musicTint.toString(), accent: HudTokens.accent.toString(), sidebar: HudTokens.colBackground.toString()})
        }
        function theme(mode: string): string {
            return HudTokens.setThemeMode(mode) ? palette() : "Unknown theme: use fixed, wallpaper or dynamic"
        }
        function status(): string { return JSON.stringify({master:fx.master,flags:fx.flags,allowed:fx.allowed,clearDesk:fx.clearDesk}) }
        function set(name: string, value: bool): string {
            if (name === 'master') fx.master = value
            else if (fx.names.includes(name)) fx.flags = Object.assign({},fx.flags,{[name]:value})
            else return 'Unknown effect'
            return status()
        }
    }
}
