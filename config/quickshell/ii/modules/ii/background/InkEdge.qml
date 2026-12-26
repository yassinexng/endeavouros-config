import QtQuick

Item {
    id: edge
    required property color tint
    HoverHandler { id: pointer; blocking: false }
    Rectangle {
        anchors.fill: parent; anchors.margins: 2
        visible: pointer.hovered
        radius: 21; color: 'transparent'; border.width: 1
        border.color: Qt.alpha(edge.tint,.34)
        rotation: (pointer.point.position.x / Math.max(1,width) - .5) * .55
        Rectangle {
            width: 42; height: 2; radius: 1; color: edge.tint
            x: Math.max(22,Math.min(parent.width-64,pointer.point.position.x-21))
            y: pointer.point.position.y < parent.height/2 ? 0 : parent.height-2
        }
    }
}
