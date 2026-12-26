import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Unified HUD value OSD: one neutral icon, one accent, one slim meter.
Item {
    id: root
    required property real value
    required property string icon
    required property string name
    property bool rotateIcon: false
    property bool scaleIcon: false
    property bool showDirection: false
    property string direction: ""
    property real from: 0
    property real to: 1

    readonly property real normalizedValue: {
        if (root.to === root.from) return 0;
        return Math.max(0, Math.min(1, (root.value - root.from) / (root.to - root.from)));
    }

    readonly property int cardWidth: 232
    readonly property int cardHeight: 56
    readonly property real elevationMargin: Appearance.sizes.elevationMargin

    implicitWidth: cardWidth + 2 * elevationMargin
    implicitHeight: cardHeight + 2 * elevationMargin

    StyledRectangularShadow {
        target: card
    }

    Rectangle {
        id: card
        anchors {
            fill: parent
            margins: root.elevationMargin
        }
        radius: HudTokens.radiusLarge
        color: HudTokens.surfaceStep1
        border.width: 1
        border.color: HudTokens.colSurfaceHigh

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 12
                rightMargin: 16
                topMargin: 12
                bottomMargin: 12
            }
            spacing: 12

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 30
                implicitHeight: 30
                radius: width / 2
                color: HudTokens.surfaceStep2

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.icon
                    iconSize: root.scaleIcon ? 18 + 4 * root.normalizedValue : 21
                    rotation: root.rotateIcon ? 180 * root.normalizedValue : 0
                    color: HudTokens.accent
                    renderType: Text.QtRendering

                    Behavior on iconSize {
                        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                    }
                    Behavior on rotation {
                        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    StyledText {
                        Layout.fillWidth: true
                        text: root.name
                        color: HudTokens.colText
                        font.family: "Inter"
                        font.pixelSize: 13
                    }

                    StyledText {
                        text: Math.round(root.normalizedValue * 100) + "%"
                        color: HudTokens.colTextHigh
                        font.family: "Inter"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        font.features: { "tnum": 1 }
                    }

                    MaterialSymbol {
                        visible: root.showDirection && root.direction !== ""
                        Layout.alignment: Qt.AlignVCenter
                        text: root.direction === "down" ? "remove" : "add"
                        iconSize: 19
                        fill: 1
                        color: HudTokens.accent
                        renderType: Text.QtRendering
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 3
                    radius: height / 2
                    color: HudTokens.colSurfaceHigh

                    Rectangle {
                        width: parent.width * root.normalizedValue
                        height: parent.height
                        radius: height / 2
                        color: HudTokens.accent

                        Behavior on width {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                    }
                }
            }
        }
    }
}
