pragma ComponentBehavior: Bound
import QtQuick
import qs.services

Item {
    id: globe
    required property color tint
    property real phase: 0
    Timer {
        interval: InkFx.battery ? 200 : 80
        running: globe.visible && InkFx.on('globe')
        repeat: true
        onTriggered: globe.phase += interval * .00035
    }
    Repeater {
        model: 6
        delegate: Rectangle {
            required property int index
            anchors.centerIn: parent
            height: globe.height
            width: index === 0 ? height : Math.max(1,height*Math.abs(Math.sin(globe.phase+index*Math.PI/5)))
            radius: width/2; color: 'transparent'; border.color: globe.tint; opacity: index ? .34 : .8
        }
    }
    Repeater {
        model: 3
        delegate: Rectangle {
            required property int index
            anchors.centerIn: parent; anchors.verticalCenterOffset: (index-1)*globe.height*.235
            height: 1; width: globe.width*(index===1 ? 1 : .87); color: globe.tint; opacity: .52
        }
    }
}
