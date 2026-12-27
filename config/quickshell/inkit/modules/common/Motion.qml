pragma Singleton

import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root

    // Motion durations in milliseconds
    readonly property int fast: Effects.duration(rawFast)
    readonly property int normal: Effects.duration(rawNormal)
    readonly property int slow: Effects.duration(rawSlow)
    readonly property int glide: Effects.duration(260)

    // Raw unscaled durations
    readonly property int rawFast: 140
    readonly property int rawNormal: 300
    readonly property int rawSlow: 420

    // Bezier curves as arrays ending in 1, 1 for QML Easing.BezierSpline
    readonly property var standardCurve: [0.25, 1.0, 0.5, 1.0, 1, 1]
    readonly property var expressiveCurve: [0.16, 1, 0.3, 1, 1, 1]
    readonly property var springCurve: [0.34, 1.56, 0.64, 1.0, 1, 1]

    // Aliases
    readonly property var curveStandard: standardCurve
    readonly property var curveExpressive: expressiveCurve
    readonly property var curveSpring: springCurve
    readonly property var easingStandard: standardCurve
    readonly property var easingExpressive: expressiveCurve
    readonly property var easingSpring: springCurve

    function duration(baseMs: int): int {
        return Effects.duration(baseMs);
    }
}
