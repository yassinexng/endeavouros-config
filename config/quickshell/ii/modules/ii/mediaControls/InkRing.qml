pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: ring
    required property var samples
    width: 38; height: 38; radius: 19; color: '#bb10100f'
    Repeater {
        model: 20
        delegate: Item {
            id: spoke
            required property int index
            anchors.fill: parent
            rotation: index*18
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 10-height; width: 2; radius: 1; color: '#fcebd6'
                height: 2+Math.min(6,(ring.samples[Math.floor(spoke.index*ring.samples.length/20)] || 0)*.006)
            }
        }
    }
}
