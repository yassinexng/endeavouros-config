import QtQuick
import qs.services

Item {
    id: depth
    anchors.fill: parent
    required property bool exposed
    required property color tint
    required property real rounding
    property Image artwork: null
    property real strength: 3
    property bool edgeLight: true
    readonly property bool tilt: exposed && visible && InkFx.on('cards')
    readonly property bool turningAllowed: exposed && visible && artwork !== null && InkFx.on('album')
    readonly property bool tracking: tilt && pointer.hovered && !turn.running
    readonly property real amplitude: strength * (InkFx.battery ? .55 : 1)
    readonly property real px: Math.max(0,Math.min(1,pointer.point.position.x/Math.max(width,1)))
    readonly property real py: Math.max(0,Math.min(1,pointer.point.position.y/Math.max(height,1)))
    property real pitch: tracking ? (1-2*py)*amplitude : 0
    property real yaw: tracking ? (2*px-1)*amplitude : 0
    property real flip: 0
    property url lastSource
    readonly property real angle: flip + yaw
    Behavior on yaw { enabled: depth.tilt; NumberAnimation { duration: 115; easing.type: Easing.OutCubic } }
    Behavior on pitch { enabled: depth.tilt; NumberAnimation { duration: 115; easing.type: Easing.OutCubic } }
    HoverHandler { id: pointer; blocking: false; enabled: depth.tilt }
    function reveal() {
        if (!turningAllowed || artwork.status !== Image.Ready) return
        if (String(lastSource) === String(artwork.source)) return
        turn.stop()
        flip = String(lastSource) ? 0 : -74
        previous.visible = flip === 0
        if (!previous.visible) flip = -74
        turn.restart()
    }
    onTurningAllowedChanged: {
        if (turningAllowed) Qt.callLater(reveal)
        else { turn.stop(); flip = 0; previous.visible = false; lastSource = '' }
    }
    Connections {
        target: depth.artwork
        function onStatusChanged() { Qt.callLater(depth.reveal) }
    }
    ShaderEffectSource {
        id: previous
        anchors.fill: parent
        visible: false
        sourceItem: depth.turningAllowed ? depth.artwork : null
        live: false
        textureSize: Qt.size(260,260)
    }
    SequentialAnimation {
        id: turn
        NumberAnimation { target: depth; property: 'flip'; to: previous.visible ? 89 : -74; duration: previous.visible ? 145 : 0; easing.type: Easing.InCubic }
        ScriptAction { script: { if (previous.visible) depth.flip = -89; previous.visible = false } }
        NumberAnimation { target: depth; property: 'flip'; to: 0; duration: InkFx.battery ? 210 : 320; easing.type: Easing.OutCubic }
        onFinished: if (depth.turningAllowed) { depth.lastSource = depth.artwork.source; previous.scheduleUpdate() }
    }
    Rectangle {
        anchors.fill: parent; radius: depth.rounding
        visible: depth.tracking && depth.edgeLight
        color: 'transparent'; border.width: 1; border.color: Qt.alpha(depth.tint,.55)
        Rectangle {
            width: Math.min(66,parent.width*.26); height: 2; radius: 1
            x: Math.max(depth.rounding, Math.min(parent.width-width-depth.rounding,depth.px*parent.width-width/2))
            y: depth.py < .5 ? 0 : parent.height-height
            color: depth.tint
        }
    }
}
