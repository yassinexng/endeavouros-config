pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common

Singleton {
    id: root

    property var events: []
    property bool loading: false
    property string lastError: ""
    readonly property string helperPath: Quickshell.env("HOME") + "/.local/bin/ink-ics-events"

    function source(): string {
        const url = Config.options?.calendar?.icsUrl ?? "";
        if (url.length > 0) return url;
        return Config.options?.calendar?.icsPath ?? "";
    }

    function refresh(): void {
        const sourcePath = root.source();
        if (sourcePath.length === 0) {
            root.events = [];
            root.lastError = "";
            root.loading = false;
            return;
        }
        root.loading = true;
        parser.command = [root.helperPath, sourcePath];
        parser.running = false;
        parser.running = true;
    }

    function countForDate(dateString: string): int {
        if (!dateString) return 0;
        return root.events.filter(event => event.start <= dateString && dateString <= event.end).length;
    }

    function titlesForDate(dateString: string): string {
        return root.events
            .filter(event => event.start <= dateString && dateString <= event.end)
            .map(event => event.title)
            .join("\n");
    }

    Process {
        id: parser
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text || "[]");
                    root.events = Array.isArray(parsed) ? parsed : [];
                    root.lastError = "";
                } catch (error) {
                    root.events = [];
                    root.lastError = String(error);
                    console.error(`[CalendarEvents] ${error}`);
                }
                root.loading = false;
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.loading = false;
                root.lastError = `ics helper exited with ${exitCode}`;
            }
        }
    }

    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()
    Connections {
        target: Config
        function onReadyChanged() { if (Config.ready) root.refresh() }
    }
}
