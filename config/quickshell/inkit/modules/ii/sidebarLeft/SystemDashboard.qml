import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item {
    id: root

    property real cpuUsage: 0
    property real memTotal: 1
    property real memUsed: 0
    property real memUsage: memUsed / Math.max(1, memTotal)
    property string uptimeStr: "Up 0m"
    property string diskStr: "0G / 0G"
    property real diskUsage: 0
    property int cpuTemp: 45

    Timer {
        id: sysTimer
        interval: 3000
        running: GlobalStates.sidebarLeftOpen && root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            statsParser.lineIdx = 0;
            if (!sysStatsProc.running) sysStatsProc.running = true;
        }
    }

    Process {
        id: sysStatsProc
        command: [
            "bash", "-c",
            `awk '{u=$2+$4; t=$2+$4+$5; if (NR==1){u1=u; t1=t;} else print int((u-u1)*100/(t-t1))}' <(head -1 /proc/stat; sleep 0.2; head -1 /proc/stat); ` +
            `free -m | awk '/Mem:/ {print $2, $3}'; ` +
            `df -h / | awk 'NR==2 {print $3, $2, $5}'; ` +
            `uptime -p 2>/dev/null || echo "up 0m"; ` +
            `cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo 45000`
        ]
        stdout: SplitParser {
            id: statsParser
            property int lineIdx: 0
            onRead: data => {
                const line = data.trim();
                if (lineIdx === 0) {
                    const cpu = parseInt(line);
                    if (!isNaN(cpu)) root.cpuUsage = Math.min(100, Math.max(0, cpu));
                } else if (lineIdx === 1) {
                    const parts = line.split(/\s+/);
                    if (parts.length >= 2) {
                        root.memTotal = parseInt(parts[0]) || 1;
                        root.memUsed = parseInt(parts[1]) || 0;
                    }
                } else if (lineIdx === 2) {
                    const parts = line.split(/\s+/);
                    if (parts.length >= 3) {
                        root.diskStr = `${parts[0]} / ${parts[1]}`;
                        root.diskUsage = parseInt(parts[2]) / 100.0 || 0;
                    }
                } else if (lineIdx === 3) {
                    root.uptimeStr = line;
                } else if (lineIdx === 4) {
                    const rawTemp = parseInt(line);
                    if (!isNaN(rawTemp)) root.cpuTemp = Math.round(rawTemp > 1000 ? rawTemp / 1000 : rawTemp);
                    lineIdx = -1;
                }
                lineIdx++;
            }
        }
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 12
        contentHeight: contentCol.implicitHeight
        clip: true

        ColumnLayout {
            id: contentCol
            width: parent.width
            spacing: 12

            // Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                MaterialSymbol {
                    text: "speed"
                    iconSize: 22
                    color: HudTokens.colCyan
                }

                StyledText {
                    text: Translation.tr("System Overview")
                    font.family: Typo.header.fontFamily
                    font.pixelSize: Typo.header.pixelSize
                    font.weight: Typo.header.weight
                    color: HudTokens.colTextHigh
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }

                StyledText {
                    text: root.uptimeStr
                    font.pixelSize: Typo.label.pixelSize
                    color: HudTokens.colDim
                    elide: Text.ElideRight
                }
            }

            // CPU Gauge Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: cpuCol.implicitHeight + 16
                radius: HudTokens.radiusMedium
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha88)
                border.width: 1
                border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)

                ColumnLayout {
                    id: cpuCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 8
                    }
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        MaterialSymbol {
                            text: "memory"
                            iconSize: 16
                            color: root.cpuUsage > 80 ? HudTokens.colPink : HudTokens.colCyan
                        }
                        StyledText {
                            text: Translation.tr("CPU Load")
                            font.pixelSize: Typo.mono.pixelSize
                            font.weight: Font.DemiBold
                            color: HudTokens.colTextHigh
                        }
                        Item { Layout.fillWidth: true }
                        StyledText {
                            text: `${root.cpuTemp}°C`
                            font.pixelSize: Typo.label.pixelSize
                            color: root.cpuTemp > 80 ? HudTokens.colPink : HudTokens.colViolet
                            font.family: Appearance.font.family.monospace
                        }
                        StyledText {
                            text: `${Math.round(root.cpuUsage)}%`
                            font.pixelSize: Typo.mono.pixelSize
                            font.weight: Font.Bold
                            font.family: Appearance.font.family.monospace
                            color: root.cpuUsage > 80 ? HudTokens.colPink : HudTokens.colCyan
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: HudTokens.radiusTiny
                        color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60)

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.max(4, parent.width * (root.cpuUsage / 100.0))
                            radius: HudTokens.radiusTiny
                            color: root.cpuUsage > 80 ? HudTokens.colPink : HudTokens.colCyan
                            Behavior on width { NumberAnimation { duration: Effects.duration(300); easing.type: Easing.OutQuad } }
                        }
                    }
                }
            }

            // RAM Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: memCol.implicitHeight + 16
                radius: HudTokens.radiusMedium
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha88)
                border.width: 1
                border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)

                ColumnLayout {
                    id: memCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 8
                    }
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        MaterialSymbol {
                            text: "storage"
                            iconSize: 16
                            color: root.memUsage > 0.85 ? HudTokens.colPink : HudTokens.colViolet
                        }
                        StyledText {
                            text: Translation.tr("Memory (RAM)")
                            font.pixelSize: Typo.mono.pixelSize
                            font.weight: Font.DemiBold
                            color: HudTokens.colTextHigh
                        }
                        Item { Layout.fillWidth: true }
                        StyledText {
                            text: `${(root.memUsed / 1024).toFixed(1)}G / ${(root.memTotal / 1024).toFixed(1)}G`
                            font.pixelSize: Typo.label.pixelSize
                            font.family: Appearance.font.family.monospace
                            color: HudTokens.colText
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: HudTokens.radiusTiny
                        color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60)

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.max(4, parent.width * Math.min(1.0, root.memUsage))
                            radius: HudTokens.radiusTiny
                            color: root.memUsage > 0.85 ? HudTokens.colPink : HudTokens.colViolet
                            Behavior on width { NumberAnimation { duration: Effects.duration(300); easing.type: Easing.OutQuad } }
                        }
                    }
                }
            }

            // Storage Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: diskCol.implicitHeight + 16
                radius: HudTokens.radiusMedium
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha88)
                border.width: 1
                border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)

                ColumnLayout {
                    id: diskCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 8
                    }
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        MaterialSymbol {
                            text: "hard_drive"
                            iconSize: 16
                            color: HudTokens.colBlue
                        }
                        StyledText {
                            text: Translation.tr("Disk Root (/)")
                            font.pixelSize: Typo.mono.pixelSize
                            font.weight: Font.DemiBold
                            color: HudTokens.colTextHigh
                        }
                        Item { Layout.fillWidth: true }
                        StyledText {
                            text: root.diskStr
                            font.pixelSize: Typo.label.pixelSize
                            font.family: Appearance.font.family.monospace
                            color: HudTokens.colText
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: HudTokens.radiusTiny
                        color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60)

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.max(4, parent.width * Math.min(1.0, root.diskUsage))
                            radius: HudTokens.radiusTiny
                            color: HudTokens.colBlue
                            Behavior on width { NumberAnimation { duration: Effects.duration(300); easing.type: Easing.OutQuad } }
                        }
                    }
                }
            }

            // Quick App Launchers Row
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                StyledText {
                    text: Translation.tr("Quick Tools")
                    font.pixelSize: Typo.mono.pixelSize
                    font.weight: Font.DemiBold
                    color: HudTokens.colDim
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    RippleButton {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        buttonRadius: HudTokens.radiusSmall
                        colBackground: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha88)
                        colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
                        colRipple: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
                        contentItem: RowLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol { text: "terminal"; iconSize: 15; color: HudTokens.colCyan }
                            StyledText { text: "Terminal"; font.pixelSize: Typo.label.pixelSize; color: HudTokens.colText }
                        }
                        onClicked: {
                            GlobalStates.sidebarLeftOpen = false;
                            Quickshell.execDetached(["kitty"]);
                        }
                    }

                    RippleButton {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        buttonRadius: HudTokens.radiusSmall
                        colBackground: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha88)
                        colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
                        colRipple: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
                        contentItem: RowLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol { text: "analytics"; iconSize: 15; color: HudTokens.colViolet }
                            StyledText { text: "Btop"; font.pixelSize: Typo.label.pixelSize; color: HudTokens.colText }
                        }
                        onClicked: {
                            GlobalStates.sidebarLeftOpen = false;
                            Quickshell.execDetached(["kitty", "-e", "btop"]);
                        }
                    }

                    RippleButton {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        buttonRadius: HudTokens.radiusSmall
                        colBackground: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha88)
                        colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
                        colRipple: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
                        contentItem: RowLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol { text: "photo_camera"; iconSize: 15; color: HudTokens.colBlue }
                            StyledText { text: "Snip"; font.pixelSize: Typo.label.pixelSize; color: HudTokens.colText }
                        }
                        onClicked: {
                            GlobalStates.sidebarLeftOpen = false;
                            Quickshell.execDetached(["bash", "-c", 'grim -g "$(slurp)" - | wl-copy']);
                        }
                    }
                }
            }
        }
    }
}
