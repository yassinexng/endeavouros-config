pragma Singleton
pragma ComponentBehavior: Bound

// Took many bits from https://github.com/caelestia-dots/shell (GPLv3)

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services.network

/**
 * Network service with nmcli.
 */
Singleton {
    id: root

    property bool wifi: true
    property bool ethernet: false

    property bool wifiEnabled: false
    readonly property bool wifiScanning: rescanProcess.running
    property double lastScanMs: 0
    onWifiEnabledChanged: {
        lastScanMs = 0;
        if (wifiEnabled) getNetworks.running = true;
    }
    property bool wifiConnecting: connectProc.running
    property WifiAccessPoint wifiConnectTarget
    readonly property list<WifiAccessPoint> wifiNetworks: []
    readonly property WifiAccessPoint active: wifiNetworks.find(n => n.active) ?? null
    readonly property list<var> friendlyWifiNetworks: [...wifiNetworks].sort((a, b) => {
        if (a.active && !b.active)
            return -1;
        if (!a.active && b.active)
            return 1;
        return b.strength - a.strength;
    })
    property string wifiStatus: "disconnected"
    property string networkName: ""
    property int networkStrength
    property var savedSsids: []
    property string connectingSsid: ""
    property bool protonActive: false
    property string protonIp: ""
    property string lastConnectionError: ""
    property string currentIp: ""
    property string currentRate: ""
    property string currentChannel: ""
    property string materialSymbol: root.ethernet
        ? "lan"
        : (root.wifiEnabled && root.wifiStatus === "connected")
            ? (
                (root.active?.strength ?? 0) > 83 ? "signal_wifi_4_bar" :
                (root.active?.strength ?? 0) > 67 ? "network_wifi" :
                (root.active?.strength ?? 0) > 50 ? "network_wifi_3_bar" :
                (root.active?.strength ?? 0) > 33 ? "network_wifi_2_bar" :
                (root.active?.strength ?? 0) > 17 ? "network_wifi_1_bar" :
                "signal_wifi_0_bar"
            )
            : (root.wifiStatus === "connecting")
                ? "signal_wifi_statusbar_not_connected"
                : (root.wifiStatus === "disconnected")
                    ? "wifi_find"
                    : (root.wifiStatus === "disabled")
                        ? "signal_wifi_off"
                        : "signal_wifi_bad"

    // Control
    function enableWifi(enabled = true): void {
        if (enableWifiProc.running) return;
        const cmd = enabled ? "on" : "off";
        enableWifiProc.exec(["nmcli", "radio", "wifi", cmd]);
    }

    function toggleWifi(): void {
        enableWifi(!wifiEnabled);
    }

    function rescanWifi(force = true): void {
        if (!wifiEnabled || wifiScanning || wifiConnecting) return;
        if (!force && Date.now() - lastScanMs < 20000) return;
        rescanProcess.running = true;
    }

    function isSaved(ssid: string): bool {
        if (!ssid) return false;
        return root.savedSsids.indexOf(ssid) !== -1;
    }

    function connectToWifiNetwork(accessPoint: WifiAccessPoint, password = ""): void {
        accessPoint.askingPassword = false;
        root.wifiConnectTarget = accessPoint;
        root.connectingSsid = accessPoint.ssid;
        root.lastConnectionError = "";
        if (password && password.length > 0) {
            connectProc.exec(["nmcli", "dev", "wifi", "connect", accessPoint.ssid, "password", password]);
        } else {
            connectProc.exec(["nmcli", "dev", "wifi", "connect", accessPoint.ssid]);
        }
    }

    function reconnectWifiNetwork(ssid = ""): void {
        const target = ssid || active?.ssid;
        if (!target) return;
        const ap = wifiNetworks.find(n => n.ssid === target);
        if (ap) {
            connectToWifiNetwork(ap);
        } else {
            root.connectingSsid = target;
            root.lastConnectionError = "";
            connectProc.exec(["nmcli", "connection", "up", "id", target]);
        }
    }

    function disconnectWifiNetwork(ssid = ""): void {
        const target = ssid || active?.ssid;
        if (target) disconnectProc.exec(["nmcli", "connection", "down", target]);
    }

    function forgetWifiNetwork(ssid: string): void {
        if (ssid) forgetProc.exec(["nmcli", "connection", "delete", ssid]);
    }

    function openPublicWifiPortal() {
        Quickshell.execDetached(["xdg-open", "https://nmcheck.gnome.org/"])
    }

    function changePassword(network: WifiAccessPoint, password: string, username = ""): void {
        network.askingPassword = false;
        root.wifiConnectTarget = network;
        root.connectingSsid = network.ssid;
        root.lastConnectionError = "";
        connectProc.exec(["nmcli", "dev", "wifi", "connect", network.ssid, "password", password]);
    }

    Process {
        id: enableWifiProc
        onExited: refreshTimer.restart()
    }

    Process {
        id: connectProc
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        stdout: SplitParser {
            onRead: line => {
                getNetworks.running = true;
            }
        }
        stderr: SplitParser {
            onRead: line => {
                root.lastConnectionError = line.trim();
                if (line.includes("Secrets were required") || line.includes("password") || line.includes("802-11-wireless-security.psk")) {
                    if (root.wifiConnectTarget) root.wifiConnectTarget.askingPassword = true;
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.lastConnectionError = "";
                root.connectingSsid = "";
                updateSavedSsids.running = true;
            } else {
                if (root.wifiConnectTarget) root.wifiConnectTarget.askingPassword = true;
            }
            root.wifiConnectTarget = null;
        }
    }

    Process {
        id: disconnectProc
        stdout: SplitParser {
            onRead: getNetworks.running = true
        }
    }

    Process {
        id: changePasswordProc
        onExited: { // Re-attempt connection after changing password
            connectProc.running = false
            connectProc.running = true
        }
    }

    Process {
        id: rescanProcess
        command: ["nmcli", "-w", "10", "dev", "wifi", "list", "--rescan", "yes"]
        onExited: code => {
            if (code === 0 && root.wifiEnabled) root.lastScanMs = Date.now();
            getNetworks.running = true;
        }
    }

    // Status update
    property var rerunQueue: []
    function restartProc(proc) {
        if (!proc.running) { proc.running = true; return }
        // Let the current read finish, then read once more; killing it would lose both
        if (root.rerunQueue.includes(proc)) return
        root.rerunQueue.push(proc)
        const again = () => {
            proc.exited.disconnect(again)
            root.rerunQueue = root.rerunQueue.filter(p => p !== proc)
            Qt.callLater(() => { proc.running = true })
        }
        proc.exited.connect(again)
    }
    function update() {
        updateConnectionType.startCheck();
        restartProc(wifiStatusProcess);
        restartProc(updateNetworkName);
        restartProc(getNetworks);
        restartProc(checkVpnProc);
        restartProc(updateWifiDetails);
        restartProc(updateSavedSsids);
    }

    Process {
        id: forgetProc
        stdout: SplitParser {
            onRead: {
                root.rescanWifi();
                updateSavedSsids.running = true;
            }
        }
    }

    Process {
        id: updateSavedSsids
        running: true
        command: ["sh", "-c", "nmcli -t -f NAME,TYPE c show 2>/dev/null | awk -F: '$NF ~ /wireless/ {sub(/:[^:]*$/, \"\"); print}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.savedSsids = text.trim().split("\n").filter(s => s.length > 0);
            }
        }
    }

    Process {
        id: checkVpnProc
        running: true
        command: ["sh", "-c", "if nmcli -t -f NAME,TYPE c show --active | grep -q '^proton:'; then echo 1 $(ip -4 -br addr show proton 2>/dev/null | awk '{print $3}' | cut -d/ -f1); else echo 0 none; fi"]
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(/\s+/);
                root.protonActive = (parts[0] === "1");
                if (parts.length > 1 && parts[1] !== "none" && parts[1].length > 0) {
                    root.protonIp = parts[1];
                } else {
                    root.protonIp = "";
                }
            }
        }
    }

    property bool protonBusy: false

    Process {
        id: protonToggleProc
        onExited: (exitCode, exitStatus) => {
            root.protonBusy = false;
            checkVpnProc.running = true;
        }
    }

    function toggleProton() {
        if (root.protonBusy) return;
        root.protonBusy = true;
        if (root.protonActive) {
            protonToggleProc.exec(["nmcli", "connection", "down", "proton"]);
        } else {
            protonToggleProc.exec(["nmcli", "connection", "up", "proton"]);
        }
    }

    Process {
        id: updateWifiDetails
        running: true
        command: ["sh", "-c", "ip -4 -br addr show wlan0 2>/dev/null | awk '{print $3}' | cut -d/ -f1; nmcli -t -f IN-USE,RATE,CHAN dev wifi list --rescan no 2>/dev/null | grep '^\\*' | head -1"]
        stdout: SplitParser {
            onRead: data => {
                if (data.includes(".")) {
                    root.currentIp = data.trim();
                } else if (data.includes(":")) {
                    const parts = data.split(":");
                    if (parts.length >= 3) {
                        root.currentRate = parts[1];
                        root.currentChannel = parts[2];
                    }
                }
            }
        }
    }

    Process {
        id: subscriber
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: refreshTimer.restart()
        }
    }

    Timer {
        id: refreshTimer
        interval: 150
        onTriggered: root.update()
    }

    Process {
        id: updateConnectionType
        property string buffer
        onStarted: buffer = ""
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE d status && nmcli -t -f CONNECTIVITY g"]
        running: true
        function startCheck() {
            root.restartProc(updateConnectionType);
        }
        stdout: SplitParser {
            onRead: data => {
                updateConnectionType.buffer += data + "\n";
            }
        }
        onExited: (exitCode, exitStatus) => {
            const lines = updateConnectionType.buffer.trim().split('\n');
            const connectivity = lines.pop() // none, limited, full
            let hasEthernet = false;
            let hasWifi = false;
            let wifiStatus = "disconnected";
            lines.forEach(line => {
                if (line.startsWith("ethernet:connected"))
                    hasEthernet = true;
                else if (line.includes("wifi:")) {
                    if (line.includes("disconnected")) {
                        wifiStatus = "disconnected"
                    }
                    else if (line.includes("connected")) {
                        hasWifi = true;
                        wifiStatus = "connected"

                        if (connectivity === "limited") {
                            hasWifi = false;
                            wifiStatus = "limited"
                        }
                    }
                    else if (line.includes("connecting")) {
                        wifiStatus = "connecting"
                    }
                    else if (line.includes("unavailable")) {
                        wifiStatus = "disabled"
                    }
                }
            });
            root.wifiStatus = wifiStatus;
            root.ethernet = hasEthernet;
            root.wifi = hasWifi;
        }
    }

    Process {
        id: updateNetworkName
        command: ["sh", "-c", "nmcli -t -f NAME c show --active | head -1"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                root.networkName = data;
            }
        }
    }


    Process {
        id: wifiStatusProcess
        command: ["nmcli", "radio", "wifi"]
        Component.onCompleted: running = true
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        stdout: StdioCollector {
            onStreamFinished: {
                root.wifiEnabled = text.trim() === "enabled";
            }
        }
    }

    Process {
        id: getNetworks
        running: true
        command: ["nmcli", "-g", "ACTIVE,SIGNAL,FREQ,SSID,BSSID,SECURITY", "d", "w", "list", "--rescan", "no"]
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        stdout: StdioCollector {
            onStreamFinished: {
                const PLACEHOLDER = "STRINGWHICHHOPEFULLYWONTBEUSED";
                const rep = new RegExp("\\\\:", "g");
                const rep2 = new RegExp(PLACEHOLDER, "g");

                const allNetworks = text.trim().split("\n").map(n => {
                    const net = n.replace(rep, PLACEHOLDER).split(":");
                    return {
                        active: net[0] === "yes",
                        strength: parseInt(net[1]),
                        frequency: parseInt(net[2]),
                        ssid: net[3],
                        bssid: net[4]?.replace(rep2, ":") ?? "",
                        security: net[5] || ""
                    };
                }).filter(n => n.ssid && n.ssid.length > 0);

                // Group networks by SSID and prioritize connected ones
                const networkMap = new Map();
                for (const network of allNetworks) {
                    const existing = networkMap.get(network.ssid);
                    if (!existing) {
                        networkMap.set(network.ssid, network);
                    } else {
                        // Prioritize active/connected networks
                        if (network.active && !existing.active) {
                            networkMap.set(network.ssid, network);
                        } else if (!network.active && !existing.active) {
                            // If both are inactive, keep the one with better signal
                            if (network.strength > existing.strength) {
                                networkMap.set(network.ssid, network);
                            }
                        }
                        // If existing is active and new is not, keep existing
                    }
                }

                const wifiNetworks = Array.from(networkMap.values());
                root.networkStrength = wifiNetworks.find(n => n.active)?.strength ?? 0;

                const rNetworks = root.wifiNetworks;

                const destroyed = rNetworks.filter(rn => !wifiNetworks.find(n => n.frequency === rn.frequency && n.ssid === rn.ssid && n.bssid === rn.bssid));
                for (const network of destroyed)
                    rNetworks.splice(rNetworks.indexOf(network), 1).forEach(n => n.destroy());

                for (const network of wifiNetworks) {
                    const match = rNetworks.find(n => n.frequency === network.frequency && n.ssid === network.ssid && n.bssid === network.bssid);
                    if (match) {
                        match.lastIpcObject = network;
                    } else {
                        rNetworks.push(apComp.createObject(root, {
                            lastIpcObject: network
                        }));
                    }
                }
            }
        }
    }

    Component {
        id: apComp

        WifiAccessPoint {}
    }
}
