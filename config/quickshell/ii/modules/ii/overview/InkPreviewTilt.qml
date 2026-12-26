import QtQuick
import qs
import qs.services

Rotation {
    id: tilt
    required property Item preview
    required property bool ready
    required property bool hovered
    required property bool pressed
    readonly property bool active: ready && preview.visible && GlobalStates.overviewOpen
        && InkFx.master && InkFx.flags.workspace && InkFx.previewSafe
    origin.x: preview.width / 2
    origin.y: preview.height / 2
    axis.x: 0.35; axis.y: 1; axis.z: 0
    angle: active && hovered && !pressed ? (InkFx.battery ? -1.4 : -2.8) : 0
    Behavior on angle {
        enabled: tilt.active && !tilt.pressed
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }
}
