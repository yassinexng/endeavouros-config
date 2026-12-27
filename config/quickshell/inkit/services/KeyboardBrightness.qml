pragma Singleton

import qs
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string ledRoot: Quickshell.env("INK_KBD_LED_ROOT") || ""
    readonly property string devicePath: ledRoot ? ledRoot + "/brightness" : ""
    property int rawValue: 0
    property int rawMax: 0
    readonly property bool available: rawMax > 0
    readonly property real value: rawMax > 0 ? rawValue / rawMax : 0

    function refresh(): void {
        if (!ledRoot) {
            findProc.running = false;
            findProc.running = true;
            return;
        }
        readProc.running = false;
        readProc.running = true;
    }

    function setValue(nextValue: real): void {
        if (!available || !devicePath) return;
        const target = Math.round(Math.max(0, Math.min(1, nextValue)) * rawMax);
        rawValue = target;
        writeProc.exec([
            "bash", "-c",
            `p='${devicePath}/brightness'; if [ -w "$p" ]; then printf '%s' '${target}' > "$p"; else pkexec sh -c "printf '%s' '${target}' > '$p'"; fi`
        ]);
    }

    Process {
        id: findProc
        command: ["bash", "-c", "find /sys/class/leds -maxdepth 2 -name max_brightness -path \"*kbd_backlight*\" -printf \"%h\\n\" | head -n 1"]
        stdout: SplitParser {
            onRead: data => {
                const found = data.trim()
                if (found) {
                    root.ledRoot = found
                    root.refresh()
                }
            }
        }
    }

    Process {
        id: readProc
        command: ["bash", "-c", `b='${devicePath}/brightness'; m='${devicePath}/max_brightness'; [ -r "$b" ] && [ -r "$m" ] && echo "$(cat "$b") $(cat "$m")"`]
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(" ");
                if (parts.length !== 2) return;
                root.rawValue = parseInt(parts[0]);
                root.rawMax = parseInt(parts[1]);
            }
        }
    }

    Process {
        id: writeProc
        onExited: (exitCode, exitStatus) => root.refresh()
    }

    Timer {
        // Only the sidebar slider shows this value
        interval: 5000
        running: root.available && GlobalStates.sidebarRightOpen
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()
}
