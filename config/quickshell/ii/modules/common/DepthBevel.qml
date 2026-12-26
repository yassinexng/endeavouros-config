import QtQuick
import qs.modules.common
import qs.services

Item {
    id: root
    anchors.fill: parent
    property real radius: HudTokens.radiusSmall
    visible: Effects.bevel

    // 1px top bevel highlight
    Rectangle {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            margins: 1
        }
        height: 1
        radius: root.radius
        color: Depth.bevelTop
    }

    // 1px bottom bevel shadow
    Rectangle {
        anchors {
            bottom: parent.bottom
            left: parent.left
            right: parent.right
            margins: 1
        }
        height: 1
        radius: root.radius
        color: Depth.bevelBottom
    }
}
