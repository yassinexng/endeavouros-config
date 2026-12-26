import QtQuick
import qs.modules.common
import qs.services

/**
 * Reusable 2px HudTokens.colViolet focus ring with 120ms in/out transitions.
 * Respects reduce motion (HUD_REDUCE_MOTION / Effects.animationsDisabled).
 */
Rectangle {
    id: root
    property bool active: parent?.focus || parent?.visualFocus || false
    property real ringRadius: parent?.radius ?? 12
    property real ringMargin: -3

    anchors.fill: parent
    anchors.margins: ringMargin
    radius: ringRadius + 2
    color: "transparent"
    border.width: 2
    border.color: HudTokens.colViolet

    scale: (active && !Effects.animationsDisabled) ? 1.0 : 0.94
    opacity: active ? 1.0 : 0.0

    Behavior on scale {
        enabled: !Effects.animationsDisabled
        NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart }
    }
    Behavior on opacity {
        enabled: !Effects.animationsDisabled
        NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart }
    }
}
