pragma Singleton

import QtQuick
import Quickshell
import qs.modules.common

Singleton {
    id: root

    // Typography presets with tabular numerals (Qt 6.7+).
    // Family: Appearance.font.family.monospace (canonical Config name).
    // Colors: HudTokens (Oxocarbon). Sizes are the canonical scale.

    readonly property var label: ({
        fontFamily: "Inter",
        pixelSize: 12,
        weight: Font.Medium,
        color: HudTokens.colMuted
    })

    readonly property var value: ({
        fontFamily: "Inter",
        pixelSize: 13,
        weight: Font.DemiBold,
        features: { "tnum": 1 },
        color: HudTokens.colText
    })

    readonly property var time: ({
        fontFamily: "Inter",
        pixelSize: 19,
        weight: Font.Medium,
        features: { "tnum": 1 },
        color: HudTokens.colText
    })

    readonly property var title: ({
        fontFamily: "Inter",
        pixelSize: 13,
        weight: Font.Bold,
        color: HudTokens.colTextHigh
    })

    readonly property var mono: ({
        fontFamily: Appearance.font.family.monospace,
        pixelSize: 12,
        features: { "tnum": 1 },
        color: HudTokens.colText
    })

    readonly property var display: ({
        fontFamily: Appearance.font.family.monospace,
        pixelSize: 28,
        weight: Font.Bold,
        features: { "tnum": 1 },
        color: HudTokens.colText
    })

    readonly property var displayXL: ({
        fontFamily: Appearance.font.family.monospace,
        pixelSize: 40,
        weight: Font.Bold,
        features: { "tnum": 1 },
        color: HudTokens.colTextHigh
    })

    readonly property var displayXXL: ({
        fontFamily: Appearance.font.family.monospace,
        pixelSize: 80,
        weight: Font.Bold,
        features: { "tnum": 1 },
        color: HudTokens.colTextHigh
    })

    readonly property var header: ({
        fontFamily: "Inter",
        pixelSize: 17,
        weight: Font.DemiBold,
        color: HudTokens.colTextHigh
    })

    readonly property var caption: ({
        fontFamily: Appearance.font.family.monospace,
        pixelSize: 10,
        weight: Font.Normal,
        color: HudTokens.colMuted
    })
}
