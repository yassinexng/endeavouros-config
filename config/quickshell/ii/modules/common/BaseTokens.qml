pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property color colBackground: "#161616"
    readonly property color colSurfaceHigh: "#2a2a2a"
    readonly property color colNeutral: "#c6c6c6"
    readonly property color colText: "#dde1e6"
    readonly property color colMuted: "#6f6f6f"
    readonly property color colCyan: "#08bdba"
    readonly property color colViolet: "#be95ff"
    readonly property color colPink: "#ee5396"
    readonly property color colBlue: "#82cfff"
    readonly property color colWhite: "#ffffff"
    readonly property color colDim: "#8d8d8d"
    readonly property color colTextHigh: "#f2f4f8"
    readonly property color colBlack: "#000000"

    readonly property color surfaceStep1: "#1b1b1b"
    readonly property color surfaceStep2: "#202020"
    readonly property color surfaceStep3: "#252525"

    readonly property real alpha4: 0.04
    readonly property real alpha8: 0.08
    readonly property real alpha12: 0.12
    readonly property real alpha18: 0.18
    readonly property real alpha25: 0.25
    readonly property real alpha40: 0.4
    readonly property real alpha60: 0.6
    readonly property real alpha88: 0.88

    readonly property int radiusSmall: 8
    readonly property int radiusMedium: 12
    readonly property int radiusLarge: 16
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
