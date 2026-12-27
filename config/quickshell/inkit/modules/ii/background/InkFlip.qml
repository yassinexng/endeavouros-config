import QtQuick
import qs.services

Rotation {
    id: flip
    required property Image cover
    required property bool playing
    readonly property bool ready: cover.visible && playing && InkFx.clearDesk && InkFx.on('album') && !InkFx.battery
    axis { x: 0; y: 1; z: 0 }
    origin.x: cover.width / 2
    origin.y: cover.height / 2
    property url previous
    property NumberAnimation turn: NumberAnimation {
        target: flip; property: 'angle'; from: -82; to: 0; duration: 250; easing.type: Easing.OutQuart
    }
    onReadyChanged: if (!ready) { turn.stop(); angle = 0 }
    property Connections changes: Connections {
        target: flip.cover
        function onStatusChanged() {
            if (flip.cover.status !== Image.Ready) return
            if (flip.ready && String(flip.previous) && flip.previous !== flip.cover.source) flip.turn.restart()
            flip.previous = flip.cover.source
        }
    }
}
