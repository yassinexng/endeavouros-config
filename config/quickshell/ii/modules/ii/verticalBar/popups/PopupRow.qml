// Popup dropdown row component
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

RippleButton {
    id: root

    property string iconName: ""
    property color iconColor: HudTokens.colText
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property color activeColor: HudTokens.colCyan
    property alias trailingContent: trailingSlot.data

    implicitWidth: parent ? parent.width : 320
    implicitHeight: subtitle ? 48 : 40
    buttonRadius: HudTokens.radiusMedium
    colBackground: active ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12) : "transparent"
    colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha88)
    colRipple: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)

    scale: (!Effects.animationsDisabled && root.down) ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: (!Effects.animationsDisabled && root.down) ? Effects.duration(70) : Effects.duration(120); easing.type: Easing.OutQuart } }

    Rectangle {
        anchors.fill: parent
        radius: HudTokens.radiusMedium
        color: "transparent"
        border.width: 1
        border.color: root.active ? root.activeColor : (root.hovered ? ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25) : "transparent")
        Behavior on border.color { ColorAnimation { duration: Effects.duration(120) } }

        Rectangle {
            visible: Effects.bevel && (root.hovered || root.active)
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: HudTokens.radiusMedium
            color: Depth.bevelTop
        }
    }

    contentItem: RowLayout {
        anchors {
            fill: parent
            leftMargin: (!Effects.animationsDisabled && root.hovered) ? 14 : 10
            rightMargin: 10
        }
        spacing: 10
        Behavior on anchors.leftMargin { NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart } }

        MaterialSymbol {
            visible: root.iconName.length > 0
            iconSize: 20
            color: root.active ? root.activeColor : root.iconColor
            text: root.iconName
            Layout.alignment: Qt.AlignVCenter
            scale: (!Effects.animationsDisabled && root.hovered) ? 1.08 : 1.0
            Behavior on scale { NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart } }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            StyledText {
                Layout.fillWidth: true
                text: root.title
                font.family: Typo.label.fontFamily
                font.pixelSize: Typo.label.pixelSize
                font.weight: root.active ? Font.Bold : Font.Medium
                color: root.active ? HudTokens.colWhite : HudTokens.colText
                elide: Text.ElideRight
            }

            StyledText {
                visible: root.subtitle.length > 0
                Layout.fillWidth: true
                text: root.subtitle
                font.family: Typo.mono.fontFamily
                font.pixelSize: Typo.caption.pixelSize
                color: root.active ? root.activeColor : HudTokens.colDim
                elide: Text.ElideRight
            }
        }

        Item {
            id: trailingSlot
            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            implicitWidth: childrenRect.width
            implicitHeight: childrenRect.height
        }
    }
}
