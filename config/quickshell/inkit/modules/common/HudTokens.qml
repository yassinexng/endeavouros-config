pragma Singleton

import QtQuick
import Quickshell
import qs.modules.common
import "InkPlacement.js" as Placement

Singleton {
    id: root

    // Runtime samples from Appearance; mode changes never modify the samplers.
    property color wallTint: "#68b6be"
    property color musicTint: "#68b6be"
    property bool albumSync: true
    property bool musicActive: false
    property string themeMode: "dynamic"
    function setThemeMode(mode: string): bool {
        if (mode !== "fixed" && mode !== "wallpaper" && mode !== "dynamic") return false
        themeMode = mode
        return true
    }
    readonly property bool fixedTheme: themeMode === "fixed"
    readonly property color dominant: fixedTheme ? BaseTokens.colCyan
        : themeMode === "dynamic" && albumSync && musicActive ? musicTint : wallTint
    readonly property real hue: Math.max(0, dominant.hslHue)
    readonly property real chroma: Math.min(0.65, dominant.hslSaturation * 1.2)
    readonly property color accent: fixedTheme ? BaseTokens.colCyan : Qt.hsla(hue, chroma, 0.78, 1)
    readonly property color wallpaperAccent: fixedTheme ? BaseTokens.colCyan
        : Qt.hsla(Math.max(0, wallTint.hslHue), Math.min(0.65, wallTint.hslSaturation * 1.2), 0.78, 1)
    readonly property color colBackground: fixedTheme ? BaseTokens.colBackground : Qt.hsla(hue, chroma * 0.80, 0.085, 1)
    readonly property color colSurfaceHigh: fixedTheme ? BaseTokens.colSurfaceHigh : Qt.hsla(hue, chroma * 0.58, 0.235, 1)
    readonly property color sidebarTint: Qt.rgba(accent.r, accent.g, accent.b, 0.13)
    readonly property color colNeutral: fixedTheme ? BaseTokens.colNeutral : "#d1dde5"
    readonly property color colText: fixedTheme ? BaseTokens.colText : "#e5edf3"
    readonly property color colMuted: fixedTheme ? BaseTokens.colNeutral : "#98a9b9"
    readonly property color colCyan: accent
    readonly property color colViolet: fixedTheme ? BaseTokens.colViolet : "#c6c6ed"
    readonly property color colPink: fixedTheme ? BaseTokens.colPink : "#ff897b"
    readonly property color colBlue: fixedTheme ? BaseTokens.colBlue : "#97c9ed"
    readonly property color colWhite: fixedTheme ? BaseTokens.colWhite : "#fffaf0"
    readonly property color colDim: fixedTheme ? BaseTokens.colDim : "#afc0cc"
    readonly property color colTextHigh: fixedTheme ? BaseTokens.colTextHigh : "#f7f5ee"
    readonly property color colBlack: BaseTokens.colBlack

    readonly property color surfaceStep1: fixedTheme ? BaseTokens.surfaceStep1 : Qt.hsla(hue, chroma * 0.70, 0.12, 1)
    readonly property color surfaceStep2: fixedTheme ? BaseTokens.surfaceStep2 : Qt.hsla(hue, chroma * 0.64, 0.15, 1)
    readonly property color surfaceStep3: fixedTheme ? BaseTokens.surfaceStep3 : Qt.hsla(hue, chroma * 0.60, 0.19, 1)
    readonly property color cardInk: fixedTheme ? Qt.alpha(colBackground, 0.93) : Qt.hsla(hue, chroma * 0.68, 0.095, 0.93)
    readonly property color edge: Qt.rgba(accent.r, accent.g, accent.b, 0.19)

    readonly property color roleBackground: colBackground
    readonly property color roleSurface: surfaceStep1
    readonly property color roleRaised: surfaceStep2
    readonly property color roleFloating: colSurfaceHigh
    readonly property color roleText: colText
    readonly property color roleMuted: colMuted
    readonly property color roleFocus: colViolet
    readonly property color roleDestructive: colPink
    readonly property color roleDisabled: fixedTheme ? BaseTokens.colMuted : colMuted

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
    readonly property int radiusWindow: 16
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
    function placement(screen) {
        const edge = Config.monitors[screen?.name]?.inkEdge ?? Config.options.bar.inkEdge
        return Placement.place(screen, edge, dockExclusiveZone, gapsOut + 1)
    }

    readonly property int gapsIn: 6
    readonly property int gapsOut: 12
}
