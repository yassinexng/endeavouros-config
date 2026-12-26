import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

Rectangle {
    id: root

    readonly property var players: MprisController.players
    readonly property var activePlayer: MprisController.activePlayer

    visible: players.length > 0
    implicitHeight: content.implicitHeight + 16
    radius: Appearance.rounding.normal
    color: Appearance.colors.colLayer1

    ColumnLayout {
        id: content
        anchors {
            fill: parent
            margins: 8
        }
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                implicitWidth: 42
                implicitHeight: 42
                radius: Appearance.rounding.small
                color: Appearance.colors.colLayer2
                clip: true

                Image {
                    id: art
                    anchors.fill: parent
                    source: Appearance.coverSource
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    text: "music_note"
                    iconSize: 24
                    color: Appearance.colors.colOnLayer2
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: -2

                StyledText {
                    Layout.fillWidth: true
                    text: root.activePlayer?.trackTitle || Translation.tr("No media")
                    elide: Text.ElideRight
                    color: Appearance.colors.colOnLayer1
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.activePlayer?.trackArtist ?? ""
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                }
            }

            RippleButton {
                implicitWidth: 30
                implicitHeight: 30
                buttonRadius: Appearance.rounding.full
                enabled: MprisController.canGoPrevious
                onClicked: MprisController.previous()
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: "skip_previous"
                    iconSize: 20
                    color: Appearance.colors.colOnLayer1
                }
            }

            RippleButton {
                implicitWidth: 30
                implicitHeight: 30
                buttonRadius: Appearance.rounding.full
                enabled: MprisController.canTogglePlaying
                onClicked: MprisController.togglePlaying()
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.activePlayer?.isPlaying ? "pause" : "play_arrow"
                    iconSize: 22
                    color: Appearance.colors.colOnLayer1
                }
            }

            RippleButton {
                implicitWidth: 30
                implicitHeight: 30
                buttonRadius: Appearance.rounding.full
                enabled: MprisController.canGoNext
                onClicked: MprisController.next()
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: "skip_next"
                    iconSize: 20
                    color: Appearance.colors.colOnLayer1
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: root.players

                delegate: RippleButton {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 28
                    buttonRadius: Appearance.rounding.small
                    toggled: modelData === root.activePlayer
                    onClicked: MprisController.setActivePlayer(modelData)
                    contentItem: StyledText {
                        anchors.centerIn: parent
                        text: modelData.identity ?? modelData.dbusName ?? Translation.tr("Player")
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnLayer1
                    }
                }
            }
        }
    }
}
