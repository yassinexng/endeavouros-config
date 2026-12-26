import QtQuick
import qs.modules.common
import qs.services

Item {
    id: root
    property real radius: HudTokens.radiusSmall
    property string size: "small" // "small" or "medium"
    visible: Effects.depthShadow

    readonly property int shadowBlur: size === "medium" ? Depth.shadowMediumBlur : Depth.shadowSmallBlur
    readonly property color shadowColor: size === "medium" ? Depth.shadowMediumColor : Depth.shadowSmallColor
    readonly property int shadowYOffset: size === "medium" ? Depth.shadowMediumYOffset : Depth.shadowSmallYOffset

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: root.shadowYOffset
        radius: root.radius
        color: root.shadowColor
    }
}
