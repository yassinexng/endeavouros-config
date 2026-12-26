import QtQuick
import qs.modules.common
import qs.services

Item {
    id: root
    implicitWidth: 24
    implicitHeight: 24
    width: 24
    height: 24

    property string text: ""
    property alias icon: root.text
    property alias name: root.text
    property real iconSize: 20
    property bool fill: false
    property bool disabled: false
    property int weight: 400
    property int opsz: 20
    property color color: disabled ? HudTokens.colMuted : HudTokens.colNeutral
    property int fadeDuration: 140

    property string _prevText: ""
    property string _currentText: root.text

    onTextChanged: {
        if (!Effects.crossFade || Effects.animationsDisabled || _currentText === text || _currentText === "") {
            _currentText = text;
            return;
        }
        _prevText = _currentText;
        _currentText = text;
        fadeAnim.restart();
    }

    ParallelAnimation {
        id: fadeAnim
        NumberAnimation {
            target: prevSymbol
            property: "opacity"
            from: 1.0
            to: 0.0
            duration: Effects.duration(root.fadeDuration)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.curveStandard
        }
        NumberAnimation {
            target: currentSymbol
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: Effects.duration(root.fadeDuration)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.curveStandard
        }
    }

    Text {
        id: prevSymbol
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        renderType: Text.NativeRendering
        text: root._prevText
        color: root.color
        opacity: 0.0
        visible: opacity > 0.001
        font {
            family: Appearance ? Appearance.font.family.iconMaterial : "Material Symbols Rounded"
            pixelSize: root.iconSize
            hintingPreference: Font.PreferNoHinting
            variableAxes: {
                "wght": root.weight,
                "opsz": root.opsz,
                "FILL": root.fill ? 1 : 0
            }
        }
        Behavior on color { ColorAnimation { duration: Effects.duration(140) } }
    }

    Text {
        id: currentSymbol
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        renderType: Text.NativeRendering
        text: root._currentText
        color: root.color
        font {
            family: Appearance ? Appearance.font.family.iconMaterial : "Material Symbols Rounded"
            pixelSize: root.iconSize
            hintingPreference: Font.PreferNoHinting
            variableAxes: {
                "wght": root.weight,
                "opsz": root.opsz,
                "FILL": root.fill ? 1 : 0
            }
        }
        Behavior on color { ColorAnimation { duration: Effects.duration(140) } }
    }
}
