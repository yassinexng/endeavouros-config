import QtQuick
import qs.services

Translate {
    id: drift
    required property int workspace
    required property bool exposed
    required property real room
    property int previous: 0
    readonly property bool live: exposed && InkFx.clearDesk && InkFx.on('workspace') && !InkFx.battery && room >= 7
    property NumberAnimation settle: NumberAnimation {
        target: drift; property: 'x'; to: 0; duration: 260; easing.type: Easing.OutCubic
    }
    onLiveChanged: if (!live) { settle.stop(); x = 0 }
    onWorkspaceChanged: {
        if (previous > 0 && workspace > 0 && live) {
            settle.from = workspace > previous ? 6 : -6
            settle.restart()
        }
        previous = workspace
    }
}
