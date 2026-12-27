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
    readonly property bool suspendSampling: fullscreen || screenLocked || scene === 'Gaming'
    readonly property int probeInterval: economize ? 5000 : 1500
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
            capsLockProc.running = true;
            recordingProc.running = true;
            gamelayerProc.running = true;
        }
    }

    Process {
        id: capsLockProc
        command: ["bash", "-c", "hyprctl devices -j | jq -r '[.keyboards[] | select(.main == true) | .capsLock] | first // false'"]
        stdout: SplitParser {
            onRead: data => {
                root.capsLock = data.trim() === "true";
            }
        }
    }

    Process {
        id: recordingProc
        command: ["pgrep", "-x", "wf-recorder"]
        onExited: (exitCode, exitStatus) => {
            root.recording = exitCode === 0;
        }
    }

    Process {
        id: gamelayerProc
        command: ["pgrep", "-f", "gamelayer.py"]
        onExited: (exitCode, exitStatus) => {
            root.gamelayerActive = exitCode === 0;
        }
    }

    GlobalShortcut {
        name: "workspaceNumber"
        description: "Hold to show workspace numbers, release to show icons"

        onPressed: {
            root.superDown = true
        }
        onReleased: {
            root.superDown = false
        }
    }
}
