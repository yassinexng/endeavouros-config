// Vertical dock media capsule and progress ring
import QtQuick.Shapes
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import qs
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.modules.ii.bar as Bar
import "popups"

MouseArea {
    id: root

    property bool borderless: Config.options.bar.borderless
    readonly property MprisPlayer activePlayer: MprisController.activePlayer
    readonly property string cleanedTitle: StringUtils.cleanMusicTitle(activePlayer?.trackTitle) || Translation.tr("No media")
    readonly property string effectiveArtUrl: Appearance.coverSource
    readonly property bool hasArt: effectiveArtUrl.length > 0

    visible: activePlayer !== null
    implicitWidth: 42
    implicitHeight: 58
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: (event) => {
        if (!activePlayer) return;
        if (event.button === Qt.LeftButton) {
            GlobalStates.mediaPopupOpen = !GlobalStates.mediaPopupOpen;
        } else if (event.button === Qt.RightButton) {
            activePlayer.togglePlaying();
        } else if (event.button === Qt.MiddleButton) {
            activePlayer.next();
        }
    }

    onWheel: (wheel) => {
        if (!activePlayer) return;
        if (wheel.angleDelta.y > 0) {
            if (activePlayer.canControl && activePlayer.volume !== undefined) {
                activePlayer.volume = Math.min(1.0, activePlayer.volume + 0.05);
            } else {
                Audio.incrementVolume();
            }
        } else if (wheel.angleDelta.y < 0) {
            if (activePlayer.canControl && activePlayer.volume !== undefined) {
                activePlayer.volume = Math.max(0.0, activePlayer.volume - 0.05);
            } else {
                Audio.decrementVolume();
            }
        }
    }

    transform: [
        Scale {
            origin.x: 21
            origin.y: 29
            xScale: (root.containsMouse && !Effects.animationsDisabled) ? 1.06 : 1.0
            yScale: (root.containsMouse && !Effects.animationsDisabled) ? 1.06 : 1.0
            Behavior on xScale { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
            Behavior on yScale { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
        },
        Translate {
            y: (root.containsMouse && !Effects.animationsDisabled) ? -1 : 0
            Behavior on y { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
        }
    ]

    Rectangle {
        id: capsuleContainer
        anchors.centerIn: parent
        width: 42
        height: 58
        radius: HudTokens.radiusLarge
        color: root.containsMouse
            ? ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
            : ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
        border.width: 0
        clip: false

        Behavior on color { ColorAnimation { duration: 90 } }

        Rectangle {
            id: mediaGlowWash
            anchors.centerIn: parent
            width: parent.width + 4
            height: parent.height + 4
            radius: HudTokens.radiusLarge
            color: (activePlayer?.isPlaying) ? ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12) : ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)
            border.width: 0
            opacity: ((activePlayer?.isPlaying || root.containsMouse) && Effects.glow && !Effects.animationsDisabled) ? 1.0 : 0.0
            visible: Effects.glow && !Effects.animationsDisabled
            Behavior on opacity { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            visible: Effects.bevel
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: HudTokens.radiusLarge
            color: Depth.bevelTop
        }
        Rectangle {
            visible: Effects.bevel
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: HudTokens.radiusLarge
            color: Depth.bevelBottom
        }

        Rectangle {
            id: mediaShimmer
            visible: Boolean(Effects.shimmer && activePlayer?.isPlaying)
            anchors.fill: parent
            radius: HudTokens.radiusLarge
            color: "transparent"
            clip: true

            Rectangle {
                id: shimmerBar
                width: parent.width * 2
                height: 12
                rotation: -30
                anchors.horizontalCenter: parent.horizontalCenter
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha4) }
                    GradientStop { position: 1.0; color: "transparent" }
                }

                NumberAnimation on y {
                    running: Boolean(root.visible && root.containsMouse && Effects.shimmer && activePlayer?.isPlaying && !Effects.animationsDisabled)
                    from: -30
                    to: capsuleContainer.height + 30
                    duration: 6000
                    loops: Animation.Infinite
                }
            }
        }


        // Perimeter progress stroke contour
        Shape {
            id: progressContour
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 4

            readonly property real progress: MprisController.progress

            readonly property color progressColor: activePlayer?.isPlaying ? HudTokens.colCyan : HudTokens.colViolet

            readonly property real l1: 13.5
            readonly property real l2: 15 * Math.PI / 2
            readonly property real l3: 11.0
            readonly property real l4: 15 * Math.PI / 2
            readonly property real l5: 27.0
            readonly property real l6: 15 * Math.PI / 2
            readonly property real l7: 11.0
            readonly property real l8: 15 * Math.PI / 2
            readonly property real l9: 13.5
            readonly property real totalPerimeter: l1 + l2 + l3 + l4 + l5 + l6 + l7 + l8 + l9
            readonly property real curDist: progress * totalPerimeter

            ShapePath {
                strokeWidth: GlobalStates.mediaPopupOpen ? 1.5 : 1.0
                strokeColor: GlobalStates.mediaPopupOpen ? HudTokens.colViolet : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                startX: 41.5
                startY: 29
                PathLine { x: 41.5; y: 42.5 }
                PathAngleArc { centerX: 26.5; centerY: 42.5; radiusX: 15; radiusY: 15; startAngle: 0; sweepAngle: 90 }
                PathLine { x: 15.5; y: 57.5 }
                PathAngleArc { centerX: 15.5; centerY: 42.5; radiusX: 15; radiusY: 15; startAngle: 90; sweepAngle: 90 }
                PathLine { x: 0.5; y: 15.5 }
                PathAngleArc { centerX: 15.5; centerY: 15.5; radiusX: 15; radiusY: 15; startAngle: 180; sweepAngle: 90 }
                PathLine { x: 26.5; y: 0.5 }
                PathAngleArc { centerX: 26.5; centerY: 15.5; radiusX: 15; radiusY: 15; startAngle: -90; sweepAngle: 90 }
                PathLine { x: 41.5; y: 29 }
            }

            ShapePath {
                strokeWidth: 2.0
                strokeColor: progressContour.curDist > 0.001 ? progressContour.progressColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 41.5; startY: 29
                PathLine { x: 41.5; y: 29 + Math.min(progressContour.l1, progressContour.curDist) }
            }

            ShapePath {
                strokeWidth: 2.0
                strokeColor: progressContour.curDist > progressContour.l1 ? progressContour.progressColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 41.5; startY: 42.5
                PathAngleArc {
                    centerX: 26.5; centerY: 42.5; radiusX: 15; radiusY: 15
                    startAngle: 0
                    sweepAngle: Math.max(0, Math.min(90, ((progressContour.curDist - progressContour.l1) / progressContour.l2) * 90))
                }
            }

            ShapePath {
                strokeWidth: 2.0
                strokeColor: progressContour.curDist > (progressContour.l1 + progressContour.l2) ? progressContour.progressColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 26.5; startY: 57.5
                PathLine {
                    x: 26.5 - Math.min(progressContour.l3, Math.max(0, progressContour.curDist - progressContour.l1 - progressContour.l2))
                    y: 57.5
                }
            }

            ShapePath {
                strokeWidth: 2.0
                strokeColor: progressContour.curDist > (progressContour.l1 + progressContour.l2 + progressContour.l3) ? progressContour.progressColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 15.5; startY: 57.5
                PathAngleArc {
                    centerX: 15.5; centerY: 42.5; radiusX: 15; radiusY: 15
                    startAngle: 90
                    sweepAngle: Math.max(0, Math.min(90, ((progressContour.curDist - progressContour.l1 - progressContour.l2 - progressContour.l3) / progressContour.l4) * 90))
                }
            }

            ShapePath {
                strokeWidth: 2.0
                strokeColor: progressContour.curDist > (progressContour.l1 + progressContour.l2 + progressContour.l3 + progressContour.l4) ? progressContour.progressColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 0.5; startY: 42.5
                PathLine {
                    x: 0.5
                    y: 42.5 - Math.min(progressContour.l5, Math.max(0, progressContour.curDist - progressContour.l1 - progressContour.l2 - progressContour.l3 - progressContour.l4))
                }
            }

            ShapePath {
                strokeWidth: 2.0
                strokeColor: progressContour.curDist > (progressContour.l1 + progressContour.l2 + progressContour.l3 + progressContour.l4 + progressContour.l5) ? progressContour.progressColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 0.5; startY: 15.5
                PathAngleArc {
                    centerX: 15.5; centerY: 15.5; radiusX: 15; radiusY: 15
                    startAngle: 180
                    sweepAngle: Math.max(0, Math.min(90, ((progressContour.curDist - progressContour.l1 - progressContour.l2 - progressContour.l3 - progressContour.l4 - progressContour.l5) / progressContour.l6) * 90))
                }
            }

            ShapePath {
                strokeWidth: 2.0
                strokeColor: progressContour.curDist > (progressContour.l1 + progressContour.l2 + progressContour.l3 + progressContour.l4 + progressContour.l5 + progressContour.l6) ? progressContour.progressColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 15.5; startY: 0.5
                PathLine {
                    x: 15.5 + Math.min(progressContour.l7, Math.max(0, progressContour.curDist - progressContour.l1 - progressContour.l2 - progressContour.l3 - progressContour.l4 - progressContour.l5 - progressContour.l6))
                    y: 0.5
                }
            }

            ShapePath {
                strokeWidth: 2.0
                strokeColor: progressContour.curDist > (progressContour.l1 + progressContour.l2 + progressContour.l3 + progressContour.l4 + progressContour.l5 + progressContour.l6 + progressContour.l7) ? progressContour.progressColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 26.5; startY: 0.5
                PathAngleArc {
                    centerX: 26.5; centerY: 15.5; radiusX: 15; radiusY: 15
                    startAngle: -90
                    sweepAngle: Math.max(0, Math.min(90, ((progressContour.curDist - progressContour.l1 - progressContour.l2 - progressContour.l3 - progressContour.l4 - progressContour.l5 - progressContour.l6 - progressContour.l7) / progressContour.l8) * 90))
                }
            }

            ShapePath {
                strokeWidth: 2.0
                strokeColor: progressContour.curDist > (progressContour.l1 + progressContour.l2 + progressContour.l3 + progressContour.l4 + progressContour.l5 + progressContour.l6 + progressContour.l7 + progressContour.l8) ? progressContour.progressColor : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 41.5; startY: 15.5
                PathLine {
                    x: 41.5
                    y: 15.5 + Math.min(progressContour.l9, Math.max(0, progressContour.curDist - progressContour.l1 - progressContour.l2 - progressContour.l3 - progressContour.l4 - progressContour.l5 - progressContour.l6 - progressContour.l7 - progressContour.l8))
                }
            }
        }


        // Centered album artwork disc and control triggers
        Rectangle {
            id: iconDisc
            anchors.centerIn: parent
            width: 32
            height: 32
            radius: HudTokens.radiusLarge
            color: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha88)
            border.width: 1
            border.color: activePlayer?.isPlaying ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40) : ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha12)
            clip: true

            MaterialSymbol {
                anchors.centerIn: parent
                visible: !root.hasArt
                text: activePlayer?.isPlaying ? "music_note" : "graphic_eq"
                iconSize: 18
                color: activePlayer?.isPlaying ? HudTokens.colCyan : HudTokens.colDim
            }

            Item {
                anchors.fill: parent
                visible: root.hasArt

                StyledImage {
                    id: albumArt
                    anchors.fill: parent
                    source: root.effectiveArtUrl
                    fillMode: Image.PreserveAspectCrop
                    cache: true
                    asynchronous: true
                    visible: false
                }

                Rectangle {
                    id: artMask
                    anchors.fill: parent
                    radius: HudTokens.radiusLarge
                    visible: false
                }

                OpacityMask {
                    anchors.fill: parent
                    source: albumArt
                    maskSource: artMask
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: iconDisc.radius
                color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha60)
                opacity: root.containsMouse ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 140 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: GlobalStates.mediaPopupOpen ? "close" : (activePlayer?.isPlaying ? "pause" : "play_arrow")
                    iconSize: 16
                    color: HudTokens.colWhite
                }
            }


        }
    }

    Bar.StyledPopup {
        hoverTarget: root
        active: !GlobalStates.mediaControlsOpen && !GlobalStates.mediaPopupOpen && root.containsMouse

        ColumnLayout {
            spacing: 4
            implicitWidth: Math.min(260, Math.max(160, trackTitleText.implicitWidth + 24))

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                MaterialSymbol {
                    text: activePlayer?.isPlaying ? "music_note" : "pause"
                    iconSize: 15
                    color: activePlayer?.isPlaying ? HudTokens.colCyan : HudTokens.colDim
                }

                StyledText {
                    id: trackTitleText
                    Layout.fillWidth: true
                    text: root.cleanedTitle || Translation.tr("Unknown Track")
                    font.pixelSize: Typo.mono.pixelSize
                    font.weight: Font.Bold
                    color: HudTokens.colTextHigh
                    elide: Text.ElideRight
                }
            }

            StyledText {
                visible: (activePlayer?.trackArtist || "").trim().length > 0
                Layout.fillWidth: true
                Layout.leftMargin: 21
                text: (activePlayer?.trackArtist || "").trim()
                font.pixelSize: Typo.label.pixelSize
                color: HudTokens.colViolet
                elide: Text.ElideRight
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                color: HudTokens.colMuted
                font.pixelSize: Typo.label.pixelSize
                text: "Click: Player | Right-click: Play/Pause"
            }
        }
    }
}
