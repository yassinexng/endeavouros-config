pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "HyprlandDataPolicy.js" as HyprlandPolicy

/**
 * Provides access to some Hyprland data not available in Quickshell.Hyprland.
 */
Singleton {
    id: root
    property var windowList: []
    property var addresses: []
    property var windowByAddress: ({})
    property var workspaces: []
    property var workspaceIds: []
    property var workspaceById: ({})
    property var activeWorkspace: null
    property var monitors: []
    property var layers: ({})
    property string lastActiveAddress: ""
    property bool refreshScheduled: false
    signal configReloaded()

    // Convenient stuff

    function toplevelsForWorkspace(workspace) {
        return ToplevelManager.toplevels.values.filter(toplevel => {
            const address = `0x${toplevel.HyprlandToplevel?.address}`;
            var win = HyprlandData.windowByAddress[address];
            return win?.workspace?.id === workspace;
        })
    }

    function hyprlandClientsForWorkspace(workspace) {
        return root.windowList.filter(win => win?.workspace?.id === workspace);
    }

    function clientForToplevel(toplevel) {
        if (!toplevel || !toplevel.HyprlandToplevel) {
            return null;
        }
        const address = `0x${toplevel?.HyprlandToplevel?.address}`;
        return root.windowByAddress[address];
    }

    // Internals

    component Query: Process {
        id: query
        property bool pending: false
        function refresh() {
            pending = HyprlandPolicy.queueOrStart(running) === "queue";
            if (!pending) running = true;
        }
        function drain() {
            if (HyprlandPolicy.shouldRerun(running, pending)) refresh();
        }
        onExited: Qt.callLater(query.drain)
    }

    function updateWindowList() {
        getClients.refresh();
    }

    function updateLayers() {
        getLayers.refresh();
    }

    function updateMonitors() {
        getMonitors.refresh();
    }

    function updateWorkspaces() {
        getWorkspaces.refresh();
        getActiveWorkspace.refresh();
    }

    function updateAll() {
        refreshScheduled = false;
        updateWindowList();
        updateMonitors();
        updateLayers();
        updateWorkspaces();
    }

    function biggestWindowForWorkspace(workspaceId) {
        const windowsInThisWorkspace = HyprlandData.windowList.filter(w => w?.workspace?.id == workspaceId);
        return windowsInThisWorkspace.reduce((maxWin, win) => {
            const maxArea = (maxWin?.size?.[0] ?? 0) * (maxWin?.size?.[1] ?? 0);
            const winArea = (win?.size?.[0] ?? 0) * (win?.size?.[1] ?? 0);
            return winArea > maxArea ? win : maxWin;
        }, null);
    }

    Component.onCompleted: {
        updateAll();
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "configreloaded") root.configReloaded();
            const parts = event.name === "windowtitlev2" ? event.parse(2) : null;
            const address = parts ? parts[0] : event.data;
            const action = HyprlandPolicy.actionFor(event.name, address, root.lastActiveAddress);
            if (action === "ignore") return;
            if (action === "title") {
                const update = HyprlandPolicy.windowTitleUpdate(parts);
                const win = update && root.windowByAddress[update.address];
                if (win && win.title !== update.title) {
                    win.title = update.title;
                    root.windowByAddressChanged();
                    root.windowListChanged();
                }
                return;
            }
            if (action === "refresh") root.lastActiveAddress = HyprlandPolicy.normalizedAddress(address);
            if (HyprlandPolicy.shouldSchedule(root.refreshScheduled)) {
                root.refreshScheduled = true;
                Qt.callLater(root.updateAll);
            }
        }
    }

    Query {
        id: getClients
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            id: clientsCollector
            onStreamFinished: {
                try {
                    const windowList = JSON.parse(clientsCollector.text)
                    if (!Array.isArray(windowList)) return;
                    let tempWinByAddress = {};
                    for (var i = 0; i < windowList.length; ++i) {
                        var win = windowList[i];
                        tempWinByAddress[win.address] = win;
                    }
                    root.windowByAddress = tempWinByAddress;
                    root.addresses = windowList.map(win => win.address);
                    root.windowList = windowList;
                } catch (e) { console.warn("[HyprlandData] clients:", e); }
            }
        }
    }

    Query {
        id: getMonitors
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            id: monitorsCollector
            onStreamFinished: {
                try {
                    const result = JSON.parse(monitorsCollector.text);
                    if (Array.isArray(result)) root.monitors = result;
                }
                catch (e) { console.warn("[HyprlandData] monitors:", e); }
            }
        }
    }

    Query {
        id: getLayers
        command: ["hyprctl", "layers", "-j"]
        stdout: StdioCollector {
            id: layersCollector
            onStreamFinished: {
                try {
                    const result = JSON.parse(layersCollector.text);
                    if (result && typeof result === "object" && !Array.isArray(result)) root.layers = result;
                }
                catch (e) { console.warn("[HyprlandData] layers:", e); }
            }
        }
    }

    Query {
        id: getWorkspaces
        command: ["hyprctl", "workspaces", "-j"]
        stdout: StdioCollector {
            id: workspacesCollector
            onStreamFinished: {
                try {
                    var rawWorkspaces = JSON.parse(workspacesCollector.text);
                    if (!Array.isArray(rawWorkspaces)) return;
                    // Filter out invalid workspace ids (e.g. lock-screen temp workspace 2147483647 - N)
                    root.workspaces = rawWorkspaces.filter(ws => ws.id >= 1 && ws.id <= 100);
                    let tempWorkspaceById = {};
                    for (var i = 0; i < root.workspaces.length; ++i) {
                        var ws = root.workspaces[i];
                        tempWorkspaceById[ws.id] = ws;
                    }
                    root.workspaceById = tempWorkspaceById;
                    root.workspaceIds = root.workspaces.map(ws => ws.id);
                } catch (e) { console.warn("[HyprlandData] workspaces:", e); }
            }
        }
    }

    Query {
        id: getActiveWorkspace
        command: ["hyprctl", "activeworkspace", "-j"]
        stdout: StdioCollector {
            id: activeWorkspaceCollector
            onStreamFinished: {
                try {
                    const result = JSON.parse(activeWorkspaceCollector.text);
                    if (result && typeof result.id === "number") root.activeWorkspace = result;
                }
                catch (e) { console.warn("[HyprlandData] activeworkspace:", e); }
            }
        }
    }
}
