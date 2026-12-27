import QtQuick
import Qt5Compat.GraphicalEffects
import qs.modules.common

DropShadow {
    required property var target
    source: target
    anchors.fill: source
    radius: HudTokens.radiusSmall
    samples: radius * 2 + 1
    color: Appearance.colors.colShadow
    transparentBorder: true
}
