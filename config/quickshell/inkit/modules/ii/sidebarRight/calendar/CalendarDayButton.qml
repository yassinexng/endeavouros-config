import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

RippleButton {
    id: button
    property string day
    property int isToday
    property bool bold
    property string dateString
    property int eventCount: 0
    property string tooltipText: ""

    Layout.fillWidth: false
    Layout.fillHeight: false
    implicitWidth: 38;
    implicitHeight: 38;

    toggled: (isToday == 1)
    buttonRadius: Appearance.rounding.small

    contentItem: Item {
        StyledText {
            anchors.fill: parent
            text: button.day
            horizontalAlignment: Text.AlignHCenter
            font.weight: button.bold ? Font.DemiBold : Font.Normal
            color: (button.isToday == 1) ? Appearance.m3colors.m3onPrimary :
                (button.isToday == 0) ? Appearance.colors.colOnLayer1 :
                Appearance.colors.colOutlineVariant

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
        }

        Rectangle {
            anchors {
                bottom: parent.bottom
                bottomMargin: 4
                horizontalCenter: parent.horizontalCenter
            }
            visible: button.eventCount > 0
            implicitWidth: 4
            implicitHeight: 4
            radius: Appearance.rounding.full
            color: button.isToday == 1 ? Appearance.m3colors.m3onPrimary : Appearance.colors.colPrimary
        }
    }

    StyledToolTip {
        extraVisibleCondition: false
        alternativeVisibleCondition: button.hovered && button.tooltipText.length > 0
        text: button.tooltipText
    }
}
