pragma ComponentBehavior: Bound
import QtQuick
import qs.services

Item {
    id: scene
    required property int workspace
    required property bool eligible
    property int previous: 0
    property int direction: 1
    property real progress: 0
    readonly property bool ready: sky.status === Image.Ready && middle.status === Image.Ready && near.status === Image.Ready
    readonly property real shift: direction * Math.sin(progress * Math.PI) * (InkFx.battery ? 0.46 : 1)
    readonly property bool live: eligible && InkFx.clearDesk && InkFx.on('mountains')
    visible: live && glide.running && ready
    opacity: Math.min(1, 12 * Math.min(progress,1-progress))
    function playIfReady() {
        if (!live || !ready || !pending.running) return
        pending.stop()
        glide.restart()
    }
    onWorkspaceChanged: {
        if (previous > 0 && workspace > 0 && eligible && InkFx.on('mountains')) {
            direction = workspace > previous ? 1 : -1
            pending.restart()
            Qt.callLater(playIfReady)
        }
        previous = workspace
    }
    onReadyChanged: if (ready) Qt.callLater(playIfReady)
    onLiveChanged: if (live) Qt.callLater(playIfReady); else glide.stop()
    Timer { id: pending; interval: 480 }
    NumberAnimation { id: glide; target: scene; property: 'progress'; from: 0; to: 1; duration: InkFx.battery ? 310 : 440; easing.type: Easing.OutSine }
    component Plate: Image {
        required property string file
        required property int rows
        width: scene.width
        height: scene.height * rows / 1152
        asynchronous: true
        cache: true
        source: scene.live ? Qt.resolvedUrl(file) : ''
    }
    Plate { id: sky; file: 'InkFar.png'; rows: 829; x: scene.shift * 3 }
    Plate { id: middle; file: 'InkMiddle.png'; rows: 582; anchors.bottom: parent.bottom; x: scene.shift * 10 }
    Plate { id: near; file: 'InkNear.png'; rows: 498; anchors.bottom: parent.bottom; x: scene.shift * 23 }
}
