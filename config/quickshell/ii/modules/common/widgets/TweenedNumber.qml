import QtQuick
import qs.modules.common
import qs.services

/**
 * TweenedNumber: Tweens smoothly over 200ms when relative delta < 10%, snaps otherwise.
 * Respects reduce motion.
 */
QtObject {
    id: root

    property real value: 0
    property real animatedValue: value
    property real duration: Effects.duration(200)

    onValueChanged: {
        const delta = Math.abs(value - animatedValue);
        const relativeChange = (value !== 0) ? (delta / Math.abs(value)) : delta;
        if (relativeChange < 0.10 && !Effects.animationsDisabled) {
            tweenAnim.to = value;
            tweenAnim.restart();
        } else {
            tweenAnim.stop();
            animatedValue = value;
        }
    }

    property NumberAnimation tweenAnim: NumberAnimation {
        target: root
        property: "animatedValue"
        duration: root.duration
        easing.type: Easing.OutQuad
    }
}
