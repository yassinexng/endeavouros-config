// Rich media player card component
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item {
    id: cardRoot

    property bool interactive: true
    property real contentCrossFadeOpacity: 1.0
    property MprisPlayer pendingPlayer: null

    readonly property list<MprisPlayer> availablePlayers: MprisController.players
    readonly property MprisPlayer activePlayer: MprisController.activePlayer

    readonly property string cleanedTitle: StringUtils.cleanMusicTitle(activePlayer?.trackTitle) || Translation.tr("No media")
    readonly property string effectiveArtUrl: GlobalStates.mediaPopupOpen ? Appearance.coverSource : ""
    readonly property bool hasArt: effectiveArtUrl.length > 0

    implicitWidth: 320
    implicitHeight: mainCol.implicitHeight + 24

    function getPlayerIcon(player) {
        if (!player) return "multimedia-player";
        const id = (player.identity || "").toLowerCase();
        const bus = (player.dbusName || "").toLowerCase();
        if (id.includes("spotify") || bus.includes("spotify")) return "com.spotify.Client";
        if (id.includes("firefox") || bus.includes("firefox")) return "firefox";
        if (id.includes("brave") || bus.includes("brave")) return "brave-browser";
        if (id.includes("chromium") || bus.includes("chromium")) return "chromium";
        if (id.includes("chrome") || bus.includes("chrome")) return "google-chrome";
        if (id.includes("vlc") || bus.includes("vlc")) return "vlc";
        if (id.includes("mpv") || bus.includes("mpv")) return "mpv";
        return "multimedia-player";
    }

    SequentialAnimation {
        id: crossFadeAnim
        NumberAnimation {
            target: cardRoot
            property: "contentCrossFadeOpacity"
            to: 0.0
            duration: 80
            easing.type: Easing.OutQuart
        }
        ScriptAction {
            script: {
                if (cardRoot.pendingPlayer) {
                    MprisController.setActivePlayer(cardRoot.pendingPlayer);
                }
            }
        }
        NumberAnimation {
            target: cardRoot
            property: "contentCrossFadeOpacity"
            to: 1.0
            duration: 80
            easing.type: Easing.OutQuart
        }
    }

    function selectPlayer(player) {
        if (!player || player === cardRoot.activePlayer) return;
        cardRoot.pendingPlayer = player;
        crossFadeAnim.restart();

        if (player.identity) activePlayerFileView.setText(player.identity);
    }

    FileView {
        id: activePlayerFileView
        path: Quickshell.env("HOME") + "/.cache/quickshell/media_active_player"
        onLoaded: {
            const saved = text().trim();
            const player = cardRoot.availablePlayers.find(p => p.identity === saved);
            if (player && !cardRoot.activePlayer?.isPlaying) MprisController.setActivePlayer(player);
        }
    }

    function formatMmSs(seconds) {
        if (isNaN(seconds) || seconds < 0) return "00:00";
        seconds = Math.floor(seconds);
        const h = Math.floor(seconds / 3600);
        const m = Math.floor((seconds % 3600) / 60);
        const s = seconds % 60;
        if (h > 0) {
            return `${h}:${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
        }
        return `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
    }

    ColumnLayout {
        id: mainCol
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            margins: 12
        }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialSymbol {
                text: "music_note"
                iconSize: 16
                color: HudTokens.colCyan
            }

            StyledText {
                text: cardRoot.activePlayer?.identity || Translation.tr("Now Playing")
                font.pixelSize: Typo.value.pixelSize
                font.weight: Font.Bold
                color: HudTokens.colViolet
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            RowLayout {
                id: playerSelectorRow
                visible: cardRoot.availablePlayers.length > 1
                spacing: 4

                Repeater {
                    model: cardRoot.availablePlayers
                    delegate: RippleButton {
                        id: chipBtn
                        required property MprisPlayer modelData
                        required property int index
                        readonly property bool isSelected: cardRoot.activePlayer === chipBtn.modelData

                        implicitWidth: 32
                        implicitHeight: 20
                        buttonRadius: HudTokens.radiusSmall
                        colBackground: isSelected ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18) : ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
                        colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
                        colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)

                        Rectangle {
                            anchors.fill: parent
                            radius: HudTokens.radiusSmall
                            color: "transparent"
                            border.width: 1
                            border.color: chipBtn.isSelected ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)
                        }

                        contentItem: RowLayout {
                            anchors.centerIn: parent
                            spacing: 4

                            Item {
                                implicitWidth: 14
                                implicitHeight: 14
                                Layout.alignment: Qt.AlignVCenter

                                IconImage {
                                    id: chipIcon
                                    anchors.fill: parent
                                    source: Quickshell.iconPath(cardRoot.getPlayerIcon(chipBtn.modelData), "")
                                }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    visible: chipIcon.status !== Image.Ready
                                    text: "music_note"
                                    iconSize: 12
                                    color: chipBtn.isSelected ? HudTokens.colCyan : HudTokens.colNeutral
                                }
                            }

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 4
                                implicitHeight: 4
                                radius: HudTokens.radiusHairline
                                color: chipBtn.modelData?.isPlaying ? HudTokens.colCyan : HudTokens.colMuted
                                Behavior on color { ColorAnimation { duration: Effects.duration(120) } }
                            }
                        }

                        onClicked: {
                            cardRoot.selectPlayer(chipBtn.modelData);
                        }
                    }
                }
            }

            Rectangle {
                implicitWidth: statusText.implicitWidth + 14
                implicitHeight: 20
                radius: HudTokens.radiusMedium
                color: activePlayer?.isPlaying ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18) : ColorUtils.applyAlpha(HudTokens.colDim, HudTokens.alpha18)
                border.width: 1
                border.color: activePlayer?.isPlaying ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40) : ColorUtils.applyAlpha(HudTokens.colDim, HudTokens.alpha40)

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 4

                    Rectangle {
                        implicitWidth: 6
                        implicitHeight: 6
                        radius: HudTokens.radiusTiny
                        color: activePlayer?.isPlaying ? HudTokens.colCyan : HudTokens.colDim
                    }

                    StyledText {
                        id: statusText
                        text: activePlayer?.isPlaying ? Translation.tr("Playing") : activePlayer?.playbackState === MprisPlaybackState.Paused ? Translation.tr("Paused") : Translation.tr("Stopped")
                        font.pixelSize: Typo.label.pixelSize
                        font.weight: Font.DemiBold
                        color: activePlayer?.isPlaying ? HudTokens.colCyan : HudTokens.colMuted
                    }
                }
            }
        }

        Rectangle {
            id: coverWrapper
            transform: [
                Rotation { origin.x: coverWrapper.width/2; origin.y: coverWrapper.height/2; axis.x: 1; axis.z: 0; angle: coverDepth.pitch },
                Rotation { origin.x: coverWrapper.width/2; origin.y: coverWrapper.height/2; axis.y: 1; axis.z: 0; angle: coverDepth.angle }
            ]
            opacity: cardRoot.contentCrossFadeOpacity
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 260
            implicitHeight: 260
            radius: HudTokens.radiusLarge
            color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
            border.width: 1
            border.color: activePlayer?.isPlaying ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40) : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
            clip: true

            Rectangle {
                anchors.fill: parent
                color: ColorUtils.applyAlpha(HudTokens.surfaceStep1, HudTokens.alpha88)
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        Layout.alignment: Qt.AlignHCenter
                        text: "album"
                        iconSize: 56
                        color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha40)
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("No Album Art")
                        font.pixelSize: Typo.label.pixelSize
                        color: HudTokens.colMuted
                    }
                }
            }

            StyledImage {
                id: albumImage
                anchors.fill: parent
                visible: cardRoot.hasArt
                source: cardRoot.effectiveArtUrl
                sourceSize: Qt.size(520, 520)
                fillMode: Image.PreserveAspectCrop
                cache: true
                asynchronous: true
            }

            InkDepth {
                id: coverDepth
                exposed: GlobalStates.mediaPopupOpen && !!cardRoot.activePlayer?.isPlaying && cardRoot.hasArt
                artwork: albumImage; strength: 9; rounding: coverWrapper.radius; tint: HudTokens.accent
            }
            Rectangle {
                anchors.fill: parent
                radius: coverWrapper.radius
                color: "transparent"
                border.width: 1
                border.color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
            }
        }

        RowLayout {
            opacity: cardRoot.contentCrossFadeOpacity
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                StyledText {
                    id: mainSongTitle
                    Layout.fillWidth: true
                    text: {
                        const title = (cardRoot.cleanedTitle || activePlayer?.trackTitle || "").trim();
                        return title.length > 0 ? title : Translation.tr("No Song Playing");
                    }
                    font.pixelSize: Typo.header.pixelSize
                    font.weight: Font.Bold
                    color: HudTokens.colTextHigh
                    elide: Text.ElideRight
                }

                StyledText {
                    id: artistSubtitle
                    Layout.fillWidth: true
                    text: {
                        const artist = (activePlayer?.trackArtist || "").trim();
                        const album = (activePlayer?.trackAlbum || "").trim();
                        if (artist.length > 0 && album.length > 0 && album !== artist) {
                            return `${artist} • ${album}`;
                        }
                        return artist.length > 0 ? artist : (album.length > 0 ? album : Translation.tr("Unknown Artist"));
                    }
                    font.pixelSize: Typo.mono.pixelSize
                    font.weight: Font.Normal
                    color: HudTokens.colNeutral
                    elide: Text.ElideRight
                }
            }

            RippleButton {
                implicitWidth: 32
                implicitHeight: 32
                buttonRadius: HudTokens.radiusLarge
                colBackground: "transparent"
                colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12)
                scale: (!Effects.animationsDisabled && down) ? 0.90 : ((!Effects.animationsDisabled && hovered) ? 1.08 : 1.0)
                Behavior on scale { NumberAnimation { duration: Effects.duration(110); easing.type: Easing.OutQuart } }

                property bool isLiked: false
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: parent.parent.isLiked ? "favorite" : "favorite_border"
                    iconSize: 20
                    color: parent.parent.isLiked ? HudTokens.colCyan : HudTokens.colNeutral
                }
                onClicked: isLiked = !isLiked
            }

            RippleButton {
                visible: (cardRoot.activePlayer !== null) && Effects.lyricsPanel
                implicitWidth: 32
                implicitHeight: 32
                buttonRadius: HudTokens.radiusLarge
                colBackground: GlobalStates.lyricsPanelOpen ? ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25) : "transparent"
                colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12)
                scale: (!Effects.animationsDisabled && down) ? 0.90 : ((!Effects.animationsDisabled && hovered) ? 1.08 : 1.0)
                Behavior on scale { NumberAnimation { duration: Effects.duration(110); easing.type: Easing.OutQuart } }

                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: "lyrics"
                    iconSize: 20
                    color: GlobalStates.lyricsPanelOpen ? HudTokens.colViolet : HudTokens.colNeutral
                }
                onClicked: GlobalStates.lyricsPanelOpen = !GlobalStates.lyricsPanelOpen
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8

            StyledText {
                text: cardRoot.formatMmSs(progressArea.pressed ? progressContainer.progressRatio * activePlayer.length : (activePlayer?.position ?? 0))
                font.pixelSize: Typo.label.pixelSize
                font.features: { "tnum": 1 }
                font.family: Typo.label.fontFamily
                color: HudTokens.colNeutral
                Layout.minimumWidth: 40
            }

            Item {
                id: progressContainer
                Layout.fillWidth: true
                implicitHeight: 16

                readonly property real progressRatio: progressArea.pressed
                    ? Math.max(0, Math.min(1, progressArea.mouseX / Math.max(1, width))) : MprisController.progress

                Rectangle {
                    id: progressTrack
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    height: progressArea.containsMouse ? 6 : 4
                    radius: HudTokens.radiusTiny
                    color: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
                    Behavior on height { NumberAnimation { duration: Effects.duration(120) } }

                    Rectangle {
                        anchors {
                            left: parent.left
                            top: parent.top
                            bottom: parent.bottom
                        }
                        width: parent.width * progressContainer.progressRatio
                        radius: HudTokens.radiusTiny
                        color: progressArea.containsMouse ? HudTokens.colViolet : HudTokens.colCyan
                        Behavior on color { ColorAnimation { duration: Effects.duration(150) } }
                    }
                }

                Rectangle {
                    id: progressKnob
                    width: 10
                    height: 10
                    radius: HudTokens.radiusTiny
                    color: HudTokens.colWhite
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(parent.width - width, (parent.width * progressContainer.progressRatio) - (width / 2)))
                    visible: progressArea.containsMouse || progressArea.pressed
                }

                MouseArea {
                    id: progressArea
                    anchors.fill: parent
                    enabled: cardRoot.interactive && !!activePlayer?.canSeek && activePlayer.length > 0
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                    function seekToMouse(mouseX) {
                        if (!activePlayer || !activePlayer.length || activePlayer.length <= 0) return;
                        const clampedX = Math.max(0, Math.min(width, mouseX));
                        const ratio = clampedX / width;
                        activePlayer.position = ratio * activePlayer.length;
                    }

                    onReleased: mouse => seekToMouse(mouse.x)
                }
            }

            StyledText {
                text: (activePlayer?.length > 0) ? cardRoot.formatMmSs(activePlayer.length) : "--:--"
                font.pixelSize: Typo.label.pixelSize
                font.features: { "tnum": 1 }
                font.family: Typo.label.fontFamily
                color: HudTokens.colMuted
                horizontalAlignment: Text.AlignRight
                Layout.minimumWidth: 40
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2
            Layout.bottomMargin: 4
            spacing: 16
            visible: cardRoot.interactive

            Item { Layout.fillWidth: true }

            RippleButton {
                implicitWidth: 32
                implicitHeight: 32
                buttonRadius: HudTokens.radiusLarge
                colBackground: "transparent"
                colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12)
                scale: (!Effects.animationsDisabled && down) ? 0.90 : ((!Effects.animationsDisabled && hovered) ? 1.08 : 1.0)
                Behavior on scale { NumberAnimation { duration: Effects.duration(110); easing.type: Easing.OutQuart } }
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: "shuffle"
                    iconSize: 18
                    color: HudTokens.colDim
                }
                onClicked: {
                    if (activePlayer && activePlayer.canControl) {
                        try { activePlayer.shuffle = !activePlayer.shuffle; } catch(e) {}
                    }
                }
            }

            RippleButton {
                implicitWidth: 36
                implicitHeight: 36
                buttonRadius: HudTokens.radiusLarge
                colBackground: "transparent"
                colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12)
                scale: (!Effects.animationsDisabled && down) ? 0.90 : ((!Effects.animationsDisabled && hovered) ? 1.08 : 1.0)
                Behavior on scale { NumberAnimation { duration: Effects.duration(110); easing.type: Easing.OutQuart } }
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: "skip_previous"
                    iconSize: 24
                    color: HudTokens.colTextHigh
                }
                onClicked: activePlayer?.previous()
            }

            RippleButton {
                implicitWidth: 46
                implicitHeight: 46
                buttonRadius: HudTokens.radiusXLarge
                colBackground: HudTokens.colTextHigh
                colBackgroundHover: HudTokens.colWhite
                colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
                scale: (!Effects.animationsDisabled && down) ? 0.93 : ((!Effects.animationsDisabled && hovered) ? 1.06 : 1.0)
                Behavior on scale { NumberAnimation { duration: Effects.duration(110); easing.type: Easing.OutQuart } }

                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: activePlayer?.isPlaying ? "pause" : "play_arrow"
                    iconSize: 26
                    color: HudTokens.colBackground
                }
                onClicked: activePlayer?.togglePlaying()
            }

            RippleButton {
                implicitWidth: 36
                implicitHeight: 36
                buttonRadius: HudTokens.radiusLarge
                colBackground: "transparent"
                colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12)
                scale: (!Effects.animationsDisabled && down) ? 0.90 : ((!Effects.animationsDisabled && hovered) ? 1.08 : 1.0)
                Behavior on scale { NumberAnimation { duration: Effects.duration(110); easing.type: Easing.OutQuart } }
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: "skip_next"
                    iconSize: 24
                    color: HudTokens.colTextHigh
                }
                onClicked: activePlayer?.next()
            }

            RippleButton {
                implicitWidth: 32
                implicitHeight: 32
                buttonRadius: HudTokens.radiusLarge
                colBackground: "transparent"
                colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12)
                scale: (!Effects.animationsDisabled && down) ? 0.90 : ((!Effects.animationsDisabled && hovered) ? 1.08 : 1.0)
                Behavior on scale { NumberAnimation { duration: Effects.duration(110); easing.type: Easing.OutQuart } }
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: "repeat"
                    iconSize: 18
                    color: HudTokens.colDim
                }
                onClicked: {
                    if (activePlayer && activePlayer.canControl) {
                        try {
                            if (activePlayer.loopStatus === "None") activePlayer.loopStatus = "Playlist";
                            else if (activePlayer.loopStatus === "Playlist") activePlayer.loopStatus = "Track";
                            else activePlayer.loopStatus = "None";
                        } catch(e) {}
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }
    }
}
