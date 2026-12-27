// Media player controller popup
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

RailPanel {
    id: root
    visible: GlobalStates.mediaPopupOpen

    function hide() {
        GlobalStates.mediaPopupOpen = false;
    }

    readonly property bool showLyrics: GlobalStates.lyricsPanelOpen && Effects.lyricsPanel && MprisController.activePlayer !== null
    naturalWidth: 348
    naturalHeight: mainContainer.implicitHeight
    WlrLayershell.namespace: "quickshell:mediaPopup"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"


    onVisibleChanged: {
        if (visible) {
            GlobalFocusGrab.addDismissable(root);
        } else {
            GlobalFocusGrab.removeDismissable(root);
            GlobalStates.lyricsPanelOpen = false;
        }
    }

    Connections {
        target: GlobalFocusGrab
        function onDismissed() {
            root.hide();
        }
    }

    Item {
        anchors.fill: parent
        focus: root.visible
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.hide();
            }
        }
    }

    IpcHandler {
        target: "mediaPopup"
        function lyrics(): void {
            GlobalStates.mediaPopupOpen = true;
            GlobalStates.lyricsPanelOpen = true;
        }
        function toggle(): void {
            GlobalStates.mediaPopupOpen = !GlobalStates.mediaPopupOpen;
        }
        function open(): void {
            GlobalStates.mediaPopupOpen = true;
        }
        function close(): void {
            GlobalStates.mediaPopupOpen = false;
        }
    }

    Rectangle {
        id: mainContainer
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 340
        radius: HudTokens.radiusLarge
        color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
        border.width: 1
        border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
        clip: true

        scale: root.visible ? 1.0 : 0.97
        opacity: root.visible ? 1.0 : 0.0
        transformOrigin: Item.Left
        Behavior on scale { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        Behavior on opacity { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }

        transform: Translate {
            x: root.visible ? 0 : -4
            Behavior on x { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        }

        implicitHeight: mainRow.implicitHeight + 16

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

        ColumnLayout {
            id: mainRow
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 8
            }
            spacing: 8

            ColumnLayout {
                id: cardLayout
                Layout.preferredWidth: 324
                Layout.maximumWidth: 324
                Layout.fillWidth: false
                Layout.alignment: Qt.AlignTop
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    Layout.topMargin: 4

                    MaterialSymbol {
                        text: "graphic_eq"
                        iconSize: 15
                        color: HudTokens.colCyan
                    }

                    StyledText {
                        text: Translation.tr("Media Player")
                        font.family: Typo.value.fontFamily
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
                        onClicked: root.hide()
                    }
                }


                // clientd actions: available even without an MPRIS player.
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 6
                    spacing: 6
                    Repeater {
                        model: ["Open clientd", "clientd lyrics"]
                        delegate: AbstractButton {
                            id: launchClientd
                            required property int index
                            required property string modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 34
                            text: modelData
                            Accessible.name: text
                            hoverEnabled: true
                            background: Rectangle {
                                radius: HudTokens.radiusMedium
                                color: launchClientd.down || launchClientd.hovered || launchClientd.visualFocus
                                    ? HudTokens.colSurfaceHigh : HudTokens.surfaceStep2
                            }
                            contentItem: Text {
                                text: launchClientd.text
                                color: launchClientd.index === 0 ? HudTokens.colCyan : HudTokens.colText
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            onClicked: {
                                Quickshell.execDetached(index === 0 ? ["clientd"] : ["clientd", "lyrics"])
                                root.hide()
                            }
                        }
                    }
                }
                // Album wallpaper sync: tint + wallpaper follow the playing cover.
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 6
                    spacing: 8

                    MaterialSymbol {
                        text: "palette"
                        iconSize: 18
                        color: HudTokens.albumSync ? HudTokens.colCyan : HudTokens.colMuted
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Translation.tr("Album wallpaper")
                        font.family: Typo.value.fontFamily
                        font.pixelSize: Typo.value.pixelSize
                        font.weight: Font.DemiBold
                        color: HudTokens.colText
                    }

                    StyledSwitch {
                        checked: HudTokens.albumSync
                        Accessible.name: Translation.tr("Match wallpaper to album art")
                        onClicked: HudTokens.albumSync = checked
                    }
                }
            // Active playback card and lyrics panel
            MusicPlayerCard {
                    id: playerCard
                    visible: MprisController.activePlayer !== null
                    Layout.fillWidth: true
                    interactive: true
                }

                ColumnLayout {
                    visible: MprisController.activePlayer === null
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    Layout.margins: 24
                    spacing: 8

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignHCenter
                        text: "music_off"
                        iconSize: 42
                        color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha40)
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("No Active Media Player")
                        font.family: Typo.title.fontFamily
                        font.pixelSize: Typo.title.pixelSize
                        font.weight: Typo.title.weight
                        color: HudTokens.colMuted
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("Start playing in Spotify, browser, or MPD")
                        font.family: Typo.label.fontFamily
                        font.pixelSize: Typo.label.pixelSize
                        color: HudTokens.colMuted
                    }
                }
            }

            Loader {
                id: lyricsPanel
                active: root.visible && root.showLyrics
                visible: active
                sourceComponent: LyricsPanel {}
                Layout.fillWidth: true
                Layout.preferredHeight: cardLayout.implicitHeight
            }
        }
    }

    Shape {
        id: popupArrow
        visible: root.dock.dx > 0
        anchors.right: mainContainer.left
        anchors.rightMargin: -1
        rotation: 180
        anchors.verticalCenter: mainContainer.verticalCenter
        width: 8
        height: 16

        ShapePath {
            strokeWidth: 1.0
            strokeColor: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
            fillColor: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
            startX: 0; startY: 0
            PathLine { x: 8; y: 8 }
            PathLine { x: 0; y: 16 }
            PathLine { x: 0; y: 0 }
        }
    }
}
