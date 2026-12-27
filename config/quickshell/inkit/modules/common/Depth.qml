pragma Singleton

import QtQuick
import Quickshell
import qs.modules.common

Singleton {
    id: root

    // Surface gradient: top edge one derived step lighter than background.
    // Canonical colors/alphas/shadows: HudTokens (generated from tokens.json).
    readonly property Gradient surfaceGradient: Gradient {
        orientation: Gradient.Vertical
        GradientStop { position: 0.0; color: HudTokens.surfaceStep1 }
        GradientStop { position: 1.0; color: HudTokens.colBackground }
    }

    // Bevel highlights
    readonly property color bevelTop: Qt.rgba(1.0, 1.0, 1.0, HudTokens.alpha4)
    readonly property color bevelBottom: Qt.rgba(0.0, 0.0, 0.0, HudTokens.alpha8)

    // Shadow values (tokens.json shadows)
    readonly property int shadowSmallBlur: HudTokens.shadowSmallBlur
    readonly property color shadowSmallColor: HudTokens.shadowSmallColor
    readonly property int shadowSmallYOffset: HudTokens.shadowSmallYOffset

    readonly property int shadowMediumBlur: HudTokens.shadowMediumBlur
    readonly property color shadowMediumColor: HudTokens.shadowMediumColor
    readonly property int shadowMediumYOffset: HudTokens.shadowMediumYOffset
}
