import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import qs.modules.common.functions

RippleButton {
    id: button

    property string buttonIcon
    property string buttonText
    property bool keyboardDown: false
    property real size: 120

    buttonRadius: (button.focus || button.down) ? 16 : 12
    colBackground: button.keyboardDown ? ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha40) :
        button.focus ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25) :
        ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha60)
    colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
    colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40)
    property color colText: (button.down || button.keyboardDown || button.focus || button.hovered) ?
        HudTokens.colCyan : HudTokens.colNeutral

    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
    background.implicitHeight: size
    background.implicitWidth: size

    // Soft glow when focused or hovered
    Rectangle {
        visible: Effects.glow && (button.focus || button.hovered)
        anchors.centerIn: parent
        width: parent.width + 8
        height: parent.height + 8
        radius: button.buttonRadius + 4
        color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
        z: -1
    }

    // Border and top inner bevel
    Rectangle {
        anchors.fill: parent
        radius: button.buttonRadius
        color: "transparent"
        border.width: 1
        border.color: (button.focus || button.hovered) ? HudTokens.colCyan : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)

        Rectangle {
            visible: Effects.bevel
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: button.buttonRadius
            color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
        }
    }

    Behavior on buttonRadius {
        NumberAnimation { duration: 140; easing.type: Easing.OutQuart }
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = true
            button.clicked()
            event.accepted = true;
        }
    }
    Keys.onReleased: (event) => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = false
            event.accepted = true;
        }
    }

    contentItem: MaterialSymbol {
        id: icon
        anchors.fill: parent
        color: button.colText
        horizontalAlignment: Text.AlignHCenter
        iconSize: 45
        text: buttonIcon
    }

    StyledToolTip {
        text: buttonText
    }
}
