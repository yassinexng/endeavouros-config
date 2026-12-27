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
    property bool abandoned: false
    readonly property var dock: HudTokens.placement(screen)
    readonly property real gutter: Math.min(280, Math.max(225, plane.depth*.16), plane.depth*.45)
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
        width: flight.interactive && (flight.frozen || flight.abandoned) ? flight.width : 0
        height: parent.height
        onClicked: flight.dismissRequested()
    }
    Item {
        id: plane
        width: flight.dock.width
        height: flight.dock.height
        readonly property bool across: flight.dock.horizontal
        readonly property bool reverse: flight.dock.dx + flight.dock.dy < 0
        readonly property real depth: across ? height : width
        readonly property real span: across ? width : height
        readonly property real p: flight.progress
        // Apply perspective perpendicular to the strip, keeping the desktop upright.
        readonly property real start: (reverse ? 24 : flight.gutter)*p
        readonly property real end: depth-(reverse ? flight.gutter : 24)*p
        readonly property real tilt: (InkFx.battery ? .105 : .15)*p
        readonly property real w: reverse ? 1+tilt : 1
        readonly property real k: (reverse ? -tilt : tilt)/Math.max(1,depth)
        readonly property real slope: (end-start)*w/Math.max(1,depth)+end*k
        readonly property real offset: span*.5*(w-sy)
        readonly property real sy: 1-.09*p
        transform: Matrix4x4 {
            matrix: plane.across ? Qt.matrix4x4(
                plane.sy,plane.span*.5*plane.k,0,plane.offset,
                0,plane.slope,0,plane.start*plane.w,
                0,0,1,0, 0,plane.k,0,plane.w) : Qt.matrix4x4(
                plane.slope,0,0,plane.start*plane.w,
                plane.span*.5*plane.k,plane.sy,0,plane.offset,
                0,0,1,0, plane.k,0,0,plane.w)
        }
        opacity: flight.frozen && p > 0 ? 1 : 0
        ClippingRectangle {
            anchors.fill: parent
            radius: 20
            color: 'transparent'
            ScreencopyView {
                id: frame
                x: -flight.dock.x
                y: -flight.dock.y
                width: flight.screen.width; height: flight.screen.height
                captureSource: flight.visible && !flight.abandoned ? flight.screen : null
                paintCursor: false; live: true
                onHasContentChanged: {
                    if (!hasContent || flight.frozen || flight.abandoned) return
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
