// Media player lyrics panel
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Rectangle {
    id: root
    signal dismissRequested()

    readonly property MprisPlayer activePlayer: MprisController.activePlayer
    readonly property string title: (activePlayer?.trackTitle ?? "").trim()
    readonly property string artist: (activePlayer?.trackArtist ?? "").trim()
    readonly property int seconds: Math.max(0, Math.round(activePlayer?.length || 0))
    readonly property string trackKey: JSON.stringify([artist, title, seconds])
    property var lines: []

    implicitWidth: 280
    radius: HudTokens.radiusLarge
    color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
    border.width: 1
    border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
    clip: true

    Rectangle {
        visible: Effects.bevel
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
        height: 1
        radius: HudTokens.radiusLarge
        color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
    }

    Rectangle {
        visible: Effects.bevel
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
        height: 1
        radius: HudTokens.radiusLarge
        color: ColorUtils.applyAlpha(HudTokens.colBlack, HudTokens.alpha40)
    }

    readonly property bool isFetching: debounce.running || !!request.item?.running
    function refresh() {
        request.active = false;
        debounce.stop();
        resumeFollow.stop();
        lines = [];
        if (title) debounce.restart();
    }
    onTrackKeyChanged: Qt.callLater(root.refresh)
    Component.onCompleted: Qt.callLater(root.refresh)
    Timer { id: debounce; interval: 140; onTriggered: request.active = true }
    Loader {
        id: request
        active: false
        sourceComponent: Process {
            id: job
            property string key
            Component.onCompleted: {
                key = root.trackKey;
                exec(["python3", Quickshell.shellPath("scripts/media/fetch_lyrics.py"),
                      root.artist, root.title, String(root.seconds), "--stdout"]);
            }
            stdout: StdioCollector {
                onStreamFinished: {
                    if (job.key === root.trackKey && job === request.item) root.parseLrc(text);
                }
            }
        }
    }

    function parseLrc(content) {
        if (!content || content.trim().length === 0) {
            root.lines = [];
            return;
        }
        const rawLines = content.split("\n");
        const parsed = [];
        const timeRegex = /\[(\d+):(\d{2}(?:[.:]\d+)?)\]/g;
        const offset = Number(content.match(/\[offset:([+-]?\d+)\]/i)?.[1] ?? 0) / 1000;
        let hasTimestamps = false;
        for (let i = 0; i < rawLines.length; i++) {
            const line = rawLines[i].trim();
            if (line.length === 0) continue;
            const stamps = line.match(timeRegex);
            if (stamps) {
                hasTimestamps = true;
                const text = line.replace(timeRegex, "").trim();
                if (!text) continue;
                for (const stamp of stamps) {
                    const parts = stamp.slice(1, -1).split(":");
                    const time = Number(parts.shift()) * 60 + Number(parts.join(".")) - offset;
                    parsed.push({time: Math.max(0, time), text});
                }
            } else if (!hasTimestamps) {
                parsed.push({ time: -1, text: line });
            }
        }
        if (hasTimestamps) {
            const timestamped = parsed.filter(p => p.time >= 0);
            timestamped.sort((a, b) => a.time - b.time);
            root.lines = timestamped;
        } else {
            root.lines = parsed;
        }
    }

    readonly property int activeLineIndex: {
        if (!lines.length || lines[0].time < 0) return -1;
        const pos = activePlayer?.position ?? 0;
        let low = 0, high = lines.length;
        while (low < high) {
            const mid = (low + high) >> 1;
            if (lines[mid].time <= pos) low = mid + 1;
            else high = mid;
        }
        return low - 1;
    }

    onActiveLineIndexChanged: Qt.callLater(root.followLine)
    Timer { id: resumeFollow; interval: 3500; onTriggered: root.followLine() }
    function followLine() {
        if (!resumeFollow.running && !listView.moving && activeLineIndex >= 0 && listView.count > activeLineIndex) {
            listView.positionViewAtIndex(activeLineIndex, ListView.Center);
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialSymbol {
                text: "lyrics"
                iconSize: 16
                color: HudTokens.colViolet
            }

            StyledText {
                text: Translation.tr("Lyrics")
                font.pixelSize: Typo.value.pixelSize
                font.weight: Font.Bold
                color: HudTokens.colText
                Layout.fillWidth: true
            }

            RippleButton {
                implicitWidth: 24
                implicitHeight: 24
                buttonRadius: HudTokens.radiusMedium
                colBackground: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60)
                colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25)
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: "close"
                    iconSize: 14
                    color: HudTokens.colText
                }
                onClicked: { root.dismissRequested(); GlobalStates.lyricsPanelOpen = false }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                visible: root.lines.length === 0
                spacing: 8

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.isFetching ? "sync" : "lyrics"
                    iconSize: 32
                    color: HudTokens.colMuted
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.isFetching ? Translation.tr("Searching lyrics...") : Translation.tr("No lyrics available")
                    font.pixelSize: Typo.mono.pixelSize
                    color: HudTokens.colMuted
                }
                Button {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !root.isFetching && root.title.length > 0
                    text: Translation.tr("Retry")
                    onClicked: root.refresh()
                }
            }

            ListView {
                id: listView
                anchors.fill: parent
                visible: root.lines.length > 0
                clip: true
                model: root.lines
                onMovementEnded: resumeFollow.restart()
                onCountChanged: Qt.callLater(root.followLine)
                spacing: 12
                boundsBehavior: Flickable.StopAtBounds

                Behavior on contentY {
                    enabled: !listView.moving && !listView.dragging
                    NumberAnimation {
                        duration: Effects.duration(160)
                        easing.type: Easing.OutQuart
                    }
                }

                delegate: Item {
                    id: lineItem
                    required property int index
                    required property var modelData
                    readonly property bool isCurrent: index === root.activeLineIndex

                    width: listView.width
                    implicitHeight: lyricText.implicitHeight + 8

                    StyledText {
                        id: lyricText
                        anchors.centerIn: parent
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: lineItem.modelData.text
                        textFormat: Text.PlainText
                        font.pixelSize: Typo.mono.pixelSize + 1
                        font.weight: Font.Medium
                        color: lineItem.isCurrent ? HudTokens.colViolet : (lineHover.containsMouse ? HudTokens.colText : HudTokens.colMuted)
                        Behavior on color { ColorAnimation { duration: Effects.duration(120) } }

                        transform: [
                            Scale {
                                origin.x: lyricText.width / 2
                                origin.y: lyricText.height / 2
                                xScale: lineItem.isCurrent ? 1.05 : 1.0
                                yScale: lineItem.isCurrent ? 1.05 : 1.0
                                Behavior on xScale { NumberAnimation { duration: Effects.duration(180); easing.type: Easing.OutQuart } }
                                Behavior on yScale { NumberAnimation { duration: Effects.duration(180); easing.type: Easing.OutQuart } }
                            }
                        ]
                    }

                    MouseArea {
                        id: lineHover
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !!root.activePlayer?.canSeek && lineItem.modelData.time >= 0
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (root.activePlayer && root.activePlayer.canSeek && lineItem.modelData.time >= 0) {
                                root.activePlayer.position = lineItem.modelData.time;
                                resumeFollow.stop();
                                Qt.callLater(root.followLine);
                            }
                        }
                    }
                }
            }
        }
    }
}
