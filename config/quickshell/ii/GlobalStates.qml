import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "services/ScenePolicy.js" as ScenePolicy
import Quickshell.Io
pragma Singleton
pragma ComponentBehavior: Bound

Singleton {
    id: root
    property bool barOpen: true
    property bool crosshairOpen: false
    property bool sidebarLeftOpen: false
    property bool sidebarRightOpen: false
    property bool mediaControlsOpen: false
    property bool osdBrightnessOpen: false
    property bool osdVolumeOpen: false
    property bool oskOpen: false
    property bool overlayOpen: false
    property bool overviewOpen: false
    property bool regionSelectorOpen: false
    property bool searchOpen: false
    property bool screenLocked: false
    property bool screenLockContainsCharacters: false
    property bool screenUnlockFailed: false
    property bool screenTranslatorOpen: false
    property bool sessionOpen: false
    property bool superDown: false
    property bool superReleaseMightTrigger: true
    property bool wallpaperSelectorOpen: false
    property bool workspaceShowNumbers: false
    property bool wifiPopupOpen: false
    property bool bluetoothPopupOpen: false
    property bool calendarPopupOpen: false
    property bool mediaPopupOpen: false
    property bool notificationPopupOpen: false
    property bool volumePopupOpen: false
    property bool resourcePopupOpen: false
    property bool batteryPopupOpen: false
    property bool lyricsPanelOpen: false
    property bool capsLock: false
    property bool recording: false
    readonly property bool powerSaver: PowerProfiles.profile === PowerProfile.PowerSaver
    property bool gamelayerActive: false
    readonly property bool capturing: recording || Privacy.screenSharing
    readonly property var selection: ScenePolicy.choose(Config.options.scene, {
        sharing: capturing, saver: powerSaver, game: gamelayerActive,
        app: Hyprland.activeToplevel?.lastIpcObject?.class ?? '',
        workspace: Hyprland.focusedMonitor?.activeWorkspace?.id ?? 0,
        battery: Battery.available && !Battery.isPluggedIn, music: MprisController.isPlaying
    })
    readonly property string scene: selection?.[0] ?? 'Standard'
    readonly property bool conceal: capturing || screenLocked || scene === 'Presentation'
    readonly property bool quietScene: conceal || ['Focus','Gaming'].includes(scene)
    readonly property bool economize: powerSaver || ['Battery','Gaming','Presentation'].includes(scene)
    readonly property bool suspendSampling: fullscreen || screenLocked || gamelayerActive
    readonly property int probeInterval: economize ? 6000 : 3000
    IpcHandler {
        target: 'inkScene'
        function status(): string {
            return JSON.stringify({scene: root.scene, reason: root.selection[1],
                probeMs: root.screenLocked ? 0 : root.probeInterval,
                sampling: !root.suspendSampling, privateView: root.conceal,
                reducedMotion: root.reduceMotion, modules: Object.keys(Config.modules)})
        }
    }
    property bool startupReady: false
    readonly property bool fullscreen: {
        const list = HyprlandData.windowList ?? [];
        const monitorId = Hyprland.focusedMonitor?.id;
        return list.some(w => w.fullscreen && (monitorId === undefined || w.monitor === monitorId));
    }
    property bool reduceMotion: (Config?.options?.appearance?.reduceMotion ?? false)
        || root.powerSaver || ['Gaming','Presentation','Battery'].includes(Config.options.scene.mode)
        || (Battery.available && !Battery.isPluggedIn && Battery.percentage <= 0.2)

    signal panelRequested(string name)
    function closeDockPopups(except) {
        panelRequested(except)
        if (except !== 'session' && sessionOpen) sessionOpen = false
        if (except !== "wifi" && wifiPopupOpen) wifiPopupOpen = false;
        if (except !== "bluetooth" && bluetoothPopupOpen) bluetoothPopupOpen = false;
        if (except !== "calendar" && calendarPopupOpen) calendarPopupOpen = false;
        if (except !== "media" && mediaPopupOpen) mediaPopupOpen = false;
        if (except !== "notification" && notificationPopupOpen) notificationPopupOpen = false;
        if (except !== "volume" && volumePopupOpen) volumePopupOpen = false;
        if (except !== "resource" && resourcePopupOpen) resourcePopupOpen = false;
        if (except !== "battery" && batteryPopupOpen) batteryPopupOpen = false;
    }

    onWifiPopupOpenChanged: {
        if (wifiPopupOpen) closeDockPopups("wifi");
    }

    onBluetoothPopupOpenChanged: {
        if (bluetoothPopupOpen) closeDockPopups("bluetooth");
    }

    onCalendarPopupOpenChanged: {
        if (calendarPopupOpen) closeDockPopups("calendar");
    }

    onMediaPopupOpenChanged: {
        if (mediaPopupOpen) {
            closeDockPopups("media");
        } else {
            lyricsPanelOpen = false;
        }
    }

    onNotificationPopupOpenChanged: {
        if (notificationPopupOpen) {
            closeDockPopups("notification");
            Notifications.timeoutAll();
            Notifications.markAllRead();
        }
    }

    onVolumePopupOpenChanged: {
        if (volumePopupOpen) closeDockPopups("volume");
    }

    onResourcePopupOpenChanged: {
        if (resourcePopupOpen) closeDockPopups("resource");
    }

    onBatteryPopupOpenChanged: {
        if (batteryPopupOpen) closeDockPopups("battery");
    }

    onSidebarRightOpenChanged: {
        if (sidebarRightOpen) {
            closeDockPopups("");
            Notifications.timeoutAll();
            Notifications.markAllRead();
        }
    }

    onSessionOpenChanged: {
        if (sessionOpen) {
            closeDockPopups("session");
        }
    }

    Timer {
        interval: 650
        running: true
        repeat: false
        onTriggered: root.startupReady = true
    }

    Timer {
        interval: root.probeInterval
        running: !root.screenLocked
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.readCapsLock();
            if (!activityProbe.running) activityProbe.running = true;
        }
    }

    property var ledPaths: null
    function readCapsLock() {
        if (ledPaths === null) ledDiscovery.running = true;
        else if (!ledPaths.length) capsLockProc.running = true;
        else for (let i = 0; i < leds.count; ++i) (leds.objectAt(i) as FileView).reload();
    }
    function updateCapsLock() {
        let on = false;
        for (let i = 0; i < leds.count; ++i) {
            const led = leds.objectAt(i) as FileView;
            if (!led.loaded) return;
            on = on || Number(led.text()) > 0;
        }
        if (leds.count) capsLock = on;
    }
    Timer { id: capsDelay; interval: 60; onTriggered: root.readCapsLock() }
    Process {
        id: ledDiscovery
        command: ["sh", "-c", "for f in /sys/class/leds/*::capslock/brightness; do [ -r \"$f\" ] && printf '%s\\n' \"$f\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const paths = this.text.trim().split("\n").filter(Boolean);
                if (JSON.stringify(paths) !== JSON.stringify(root.ledPaths)) root.ledPaths = paths;
                if (!paths.length) capsLockProc.running = true;
            }
        }
    }
    Instantiator {
        id: leds
        model: root.ledPaths ?? []
        delegate: FileView {
            required property string modelData
            path: modelData
            printErrors: false
            onLoaded: Qt.callLater(root.updateCapsLock)
            onLoadFailed: ledDiscovery.running = true
        }
    }
    Process {
        id: capsLockProc
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const keyboard = JSON.parse(this.text).keyboards.find(k => k.main);
                    if (!leds.count) root.capsLock = !!keyboard?.capsLock;
                } catch (e) { console.warn("[CapsLock] devices:", e); }
            }
        }
    }

    // pgrep -a loses comm. Keep the exact name and read argv only for Python candidates.
    FileView { id: argv; preload: false; blockAllReads: true; printErrors: false }
    Process {
        id: activityProbe
        command: ["pgrep", "-lx", "wf-recorder|python[0-9.]*|gamelayer[.]py"]
        stdout: StdioCollector {
            onStreamFinished: {
                const state = ScenePolicy.activity(this.text, pid => {
                    argv.path = `/proc/${pid}/cmdline`;
                    const args = argv.text();
                    argv.path = "";
                    return args;
                });
                root.recording = state.recording;
                root.gamelayerActive = state.game;
            }
        }
    }

    Instantiator {
        model: [
            {name: "workspaceNumber", description: "Hold to show workspace numbers, release to show icons"},
            {name: "inkCapsLock", description: "Refresh the Caps Lock indicator"}
        ]
        delegate: Scope {
            id: binding
            required property var modelData
            GlobalShortcut {
                name: binding.modelData.name
                description: binding.modelData.description
                onPressed: {
                    if (binding.modelData.name === "workspaceNumber") root.superDown = true;
                    else if (binding.modelData.name === "inkCapsLock") capsDelay.restart();
                }
                onReleased: if (binding.modelData.name === "workspaceNumber") root.superDown = false
            }
        }
    }
}
