pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // Blue-black glass, warm paper and a highlight sampled from the wallpaper.
    // While music plays, the album art takes over (see Appearance.qml).
    property color wallTint: "#68b6be"
    property color musicTint: "#68b6be"
    property bool albumSync: true
    property bool musicActive: false
    readonly property color dominant: musicActive ? musicTint : wallTint
    readonly property real hue: Math.max(0, dominant.hslHue)
    readonly property real chroma: Math.min(0.65, dominant.hslSaturation * 1.2)
    readonly property color accent: Qt.hsla(hue, chroma, 0.78, 1)
    readonly property color colBackground: Qt.hsla(hue, chroma * 0.80, 0.085, 1)
    readonly property color colSurfaceHigh: Qt.hsla(hue, chroma * 0.58, 0.235, 1)
    readonly property color sidebarTint: Qt.rgba(accent.r, accent.g, accent.b, 0.13)
    readonly property color colNeutral: "#d1dde5"
    readonly property color colText: "#e5edf3"
    readonly property color colMuted: "#98a9b9"
    readonly property color colCyan: accent
    readonly property color colViolet: "#c6c6ed"
    readonly property color colPink: "#ff897b"
    readonly property color colBlue: "#97c9ed"
    readonly property color colWhite: "#fffaf0"
    readonly property color colDim: "#afc0cc"
    readonly property color colTextHigh: "#f7f5ee"
    readonly property color colBlack: "#000000"

    readonly property color surfaceStep1: Qt.hsla(hue, chroma * 0.70, 0.12, 1)
    readonly property color surfaceStep2: Qt.hsla(hue, chroma * 0.64, 0.15, 1)
    readonly property color surfaceStep3: Qt.hsla(hue, chroma * 0.60, 0.19, 1)
    readonly property color cardInk: Qt.hsla(hue, chroma * 0.68, 0.095, 0.93)
    readonly property color edge: Qt.rgba(accent.r, accent.g, accent.b, 0.19)

    readonly property real alpha4: 0.04
    readonly property real alpha8: 0.08
    readonly property real alpha12: 0.12
    readonly property real alpha18: 0.18
    readonly property real alpha25: 0.25
    readonly property real alpha40: 0.4
    readonly property real alpha60: 0.6
    readonly property real alpha88: 0.88

    readonly property int radiusSmall: 7
    readonly property int radiusMedium: 13
    readonly property int radiusLarge: 20
    readonly property int radiusHairline: 2
    readonly property int radiusTiny: 4
    readonly property int radiusXLarge: 24
    readonly property int radiusFull: 9999

    readonly property int shadowSmallBlur: 12
    readonly property color shadowSmallColor: "#0f000000"
    readonly property int shadowSmallYOffset: 2
    readonly property int shadowMediumBlur: 20
    readonly property color shadowMediumColor: "#1a000000"
    readonly property int shadowMediumYOffset: 4

    readonly property int space0: 0
    readonly property int space1: 1
    readonly property int space2: 2
    readonly property int space4: 4
    readonly property int space5: 5
    readonly property int space6: 6
    readonly property int space8: 8
    readonly property int space10: 10
    readonly property int space12: 12
    readonly property int space16: 16
    readonly property int space20: 20
    readonly property int space24: 24

    readonly property int dockWidth: 54
    readonly property int dockExclusiveZone: 54

    readonly property int gapsIn: 6
    readonly property int gapsOut: 12
}
