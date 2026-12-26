import QtQuick
import qs.modules.common
import qs.services

/**
 * Reusable icon hover behavior: scale 1.04, translate -1px, 120ms.
 * Plate-only hover for neutral icons.
 * Respects reduce motion.
 */
Item {
    id: root
    property bool hovered: parent?.containsMouse || parent?.hovered || false
    property bool plateOnly: false
    property real targetScale: (hovered && !plateOnly && !Effects.animationsDisabled) ? 1.04 : 1.0
    property real targetTranslateY: (hovered && !plateOnly && !Effects.animationsDisabled) ? -1 : 0

    Component.onCompleted: {
        if (parent && (!parent.transform || parent.transform.length === 0)) {
            parent.transform = [scaleTrans, translateTrans];
        }
    }

    Scale {
        id: scaleTrans
        origin.x: parent ? parent.width / 2 : 0
        origin.y: parent ? parent.height / 2 : 0
        xScale: root.targetScale
        yScale: root.targetScale
        Behavior on xScale {
            enabled: !Effects.animationsDisabled
            NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart }
        }
        Behavior on yScale {
            enabled: !Effects.animationsDisabled
            NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart }
        }
    }

    Translate {
        id: translateTrans
        y: root.targetTranslateY
        Behavior on y {
            enabled: !Effects.animationsDisabled
            NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart }
        }
    }
}
