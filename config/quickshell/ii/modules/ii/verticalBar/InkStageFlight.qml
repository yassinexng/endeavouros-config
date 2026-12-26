pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services
import qs.modules.common

PanelWindow {
    id: flight
    required property var timing
    required property bool interactive
    property bool restoring: false
    signal captured()
    signal finished()
    signal dismissRequested()
    WlrLayershell.namespace: 'ink-stage-flight'
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusiveZone: 0
    anchors { left: true; right: true; top: true; bottom: true }
    mask: Region { item: dismissArea }
    color: 'transparent'
    property real progress: 0
    property bool frozen: false
    readonly property real gutter: Math.min(280, Math.max(225, plane.width*.16))
    function moveTo(goal) {
        if (travel.running && travel.to === goal) return
        travel.stop()
        restoring = goal === 0
        const remaining = Math.abs(goal-progress)
        if (remaining < .0001) {
            progress = goal
            if (restoring) finished()
            return
        }
        travel.from = progress
        travel.to = goal
        travel.duration = Math.max(1,Math.round(remaining*(restoring ? timing.closeMs : timing.openMs)))
        travel.start()
    }
    NumberAnimation {
        id: travel; target: flight; property: 'progress'; from: 0; to: 1
        easing.type: Easing.BezierSpline
        easing.bezierCurve: flight.timing.curve
        onFinished: if (flight.restoring) flight.finished()
    }
    Rectangle {
        anchors.fill: parent
        color: '#11100f'
        opacity: flight.frozen ? Math.min(1,flight.progress*2.5) : 0
    }
    MouseArea {
        id: dismissArea
        width: flight.interactive && flight.frozen ? flight.width : 0
        height: parent.height
        onClicked: flight.dismissRequested()
    }
    Item {
        id: plane
        width: flight.screen.width-HudTokens.dockWidth
        height: flight.screen.height
        readonly property real p: flight.progress
        // Map the desktop to a trapezoid. Pin the left edge just beyond
        // the previews and keep the receding right edge inside the rail.
        readonly property real leftEdge: flight.gutter*p
        readonly property real rightEdge: width-24*p
        readonly property real k: (InkFx.battery ? .105 : .15)*p/Math.max(1,width)
        readonly property real sy: 1-.09*p
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(
                (plane.rightEdge-plane.leftEdge)/Math.max(1,plane.width)+plane.rightEdge*plane.k,0,0,plane.leftEdge,
                plane.height*.5*plane.k,plane.sy,0,plane.height*.5*(1-plane.sy),
                0,0,1,0, plane.k,0,0,1)
        }
        opacity: flight.frozen && p > 0 ? 1 : 0
        ClippingRectangle {
            anchors.fill: parent
            radius: 20
            color: 'transparent'
            ScreencopyView {
                id: frame
                x: -HudTokens.dockWidth
                width: flight.screen.width; height: flight.screen.height
                captureSource: flight.visible ? flight.screen : null
                paintCursor: false; live: true
                onHasContentChanged: {
                    if (!hasContent || flight.frozen) return
                    live = false
                    flight.frozen = true
                    flight.captured()
                }
            }
            Rectangle {
                anchors.fill: parent
                opacity: plane.p*.5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: '#14ffffff' }
                    GradientStop { position: 0.42; color: 'transparent' }
                    GradientStop { position: 1; color: '#48000000' }
                }
            }
        }
    }
}
