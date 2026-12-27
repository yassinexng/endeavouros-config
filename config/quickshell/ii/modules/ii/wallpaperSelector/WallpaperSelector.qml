import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    // Built once in a quiet moment and then only shown and hidden: building takes most of a second.
    property bool warm: false
    Timer {
        interval: 12000
        running: GlobalStates.startupReady && !root.warm && !GlobalStates.powerSaver && !Config.options.wallpaperSelector.useSystemFileDialog
        onTriggered: root.warm = true
    }

    Loader {
        id: wallpaperSelectorLoader
        active: GlobalStates.wallpaperSelectorOpen || root.warm

        sourceComponent: PanelWindow {
            id: panelWindow
            property alias picker: content
            readonly property HyprlandMonitor monitor: Hyprland.monitorFor(panelWindow.screen)
            property bool monitorIsFocused: (Hyprland.focusedMonitor?.id == monitor?.id)

            visible: false
            function sync() {
                if (GlobalStates.wallpaperSelectorOpen) {
                    const focused = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name);
                    if (focused && panelWindow.screen !== focused) panelWindow.screen = focused;
                    panelWindow.visible = true;
                    GlobalFocusGrab.addDismissable(panelWindow);
                } else {
                    GlobalFocusGrab.removeDismissable(panelWindow);
                    panelWindow.visible = false;
                    content.reset();
                }
            }
            Connections {
                target: GlobalStates
                function onWallpaperSelectorOpenChanged() { panelWindow.sync(); }
            }

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:wallpaperSelector"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            color: "transparent"

            anchors.top: true
            margins {
                top: Config?.options.bar.vertical ? Appearance.sizes.hyprlandGapsOut : Appearance.sizes.barHeight + Appearance.sizes.hyprlandGapsOut
            }

            mask: Region {
                item: content
            }

            implicitHeight: Appearance.sizes.wallpaperSelectorHeight
            implicitWidth: Appearance.sizes.wallpaperSelectorWidth

            Component.onCompleted: {
                if (GlobalStates.wallpaperSelectorOpen) panelWindow.sync();
            }
            Component.onDestruction: {
                GlobalFocusGrab.removeDismissable(panelWindow);
            }
            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    GlobalStates.wallpaperSelectorOpen = false;
                }
            }

            WallpaperSelectorContent {
                id: content
                monitorIsFocused: panelWindow.monitorIsFocused
                anchors {
                    fill: parent
                }
            }
        }
    }

    function toggleWallpaperSelector() {
        if (Config.options.wallpaperSelector.useSystemFileDialog) {
            Wallpapers.openFallbackPicker(Appearance.m3colors.darkmode);
            return;
        }
        GlobalStates.wallpaperSelectorOpen = !GlobalStates.wallpaperSelectorOpen
    }

    IpcHandler {
        target: "wallpaperSelector"

        function discover(): void {
            GlobalStates.wallpaperSelectorOpen = true
            Qt.callLater(() => {
                if (wallpaperSelectorLoader.item) wallpaperSelectorLoader.item.picker.online = true
            })
        }

        function resultCount(): int {
            return wallpaperSelectorLoader.item?.picker.onlineCount ?? -1
        }

        function toggle(): void {
            root.toggleWallpaperSelector();
        }

        function random(): void {
            Wallpapers.randomFromCurrentFolder();
        }
    }

    GlobalShortcut {
        name: "wallpaperSelectorToggle"
        description: "Toggle wallpaper selector"
        onPressed: {
            root.toggleWallpaperSelector();
        }
    }

    GlobalShortcut {
        name: "wallpaperSelectorRandom"
        description: "Select random wallpaper in current folder"
        onPressed: {
            Wallpapers.randomFromCurrentFolder();
        }
    }
}
