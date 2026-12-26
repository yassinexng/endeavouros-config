import QtQuick
import qs.modules.common
import qs.services
import qs.modules.common.functions

Rectangle {
    id: root

    property color plateColor: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
    property color plateBorderColor: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)
    property int plateBorderWidth: 1
    property real plateRadius: 12
    property bool showBevel: true
    property bool showShadow: false
    property string shadowSize: "small"

    radius: plateRadius
    color: plateColor
    border.width: plateBorderWidth
    border.color: plateBorderColor

    DepthShadow {
        anchors.fill: parent
        radius: root.plateRadius
        size: root.shadowSize
        visible: root.showShadow && Effects.depthShadow
    }

    DepthBevel {
        anchors.fill: parent
        radius: root.plateRadius
        visible: root.showBevel && Effects.bevel
    }
}
