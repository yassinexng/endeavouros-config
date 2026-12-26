// Dock popup shell
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

PanelWindow {
    id: root

    property string popupId: ""
    property bool popupVisible: false
    property alias contentItem: contentPlaceholder.data
    property real contentWidth: 360
    property real contentMaxHeight: 560
    property real customImplicitHeight: mainContainer.implicitHeight
    property real arrowYOffset: 32
    property bool arrowAnchoredToBottom: true
    property bool arrowVisible: true
    property bool anchorToBottom: true
    property int customBottomMargin: 16
    property var onHideCallback: null

    function hide(): void {
        if (onHideCallback) {
            onHideCallback();
        } else {
            root.popupVisible = false;
        }
    }

    visible: popupVisible
    exclusiveZone: 0
    implicitWidth: contentWidth + 8
    implicitHeight: Math.min(contentMaxHeight, mainContainer.implicitHeight)
    WlrLayershell.namespace: "quickshell:" + (popupId ? popupId + "Popup" : "dockPopup")
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    anchors {
        right: true
        bottom: root.anchorToBottom
    }
    margins {
        right: 58
        bottom: root.anchorToBottom ? root.customBottomMargin : 0
    }

    onVisibleChanged: {
        if (visible) {
            GlobalFocusGrab.addDismissable(root);
        } else {
            GlobalFocusGrab.removeDismissable(root);
        }
    }

    Connections {
        target: GlobalFocusGrab
        function onDismissed() {
            root.hide();
        }
    }

    Item {
        anchors.fill: parent
        focus: root.visible
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.hide();
            }
        }
    }

    IpcHandler {
        target: root.popupId ? (root.popupId + "Popup") : "dockPopup"
        function toggle(): void {
            root.popupVisible = !root.popupVisible;
        }
        function open(): void {
            root.popupVisible = true;
        }
        function close(): void {
            root.hide();
        }
    }

    Item {
        id: popupContent
        anchors.fill: parent

        scale: root.visible ? 1.0 : 0.97
        opacity: root.visible ? 1.0 : 0.0
        transformOrigin: root.anchorToBottom ? Item.BottomRight : Item.Right
        Behavior on scale { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        Behavior on opacity { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }

        transform: Translate {
            x: root.visible ? 0 : 4
            Behavior on x { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        }

        // Shell surface
        Rectangle {
            id: mainContainer
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.contentWidth
            radius: HudTokens.radiusLarge
            color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
            border.width: 1
            border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
            clip: true

            gradient: Gradient {
                GradientStop { position: 0.0; color: ColorUtils.applyAlpha(HudTokens.surfaceStep1, HudTokens.alpha88) }
                GradientStop { position: 1.0; color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88) }
            }

            Rectangle {
                visible: Effects.bevel
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                radius: HudTokens.radiusLarge
                color: Depth.bevelTop
            }

            Rectangle {
                visible: Effects.bevel
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                radius: HudTokens.radiusLarge
                color: Depth.bevelBottom
            }

            Item {
                id: contentPlaceholder
                anchors.fill: parent
            }
        }

        Shape {
            id: popupArrow
            anchors.left: mainContainer.right
            anchors.leftMargin: -1
            anchors.bottom: root.arrowAnchoredToBottom ? mainContainer.bottom : undefined
            anchors.top: !root.arrowAnchoredToBottom ? mainContainer.top : undefined
            anchors.bottomMargin: root.arrowAnchoredToBottom ? root.arrowYOffset : 0
            anchors.topMargin: !root.arrowAnchoredToBottom ? root.arrowYOffset : 0
            width: 8
            height: 16
            visible: root.arrowVisible

            ShapePath {
                strokeWidth: 1.0
                strokeColor: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
                fillColor: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
                startX: 0; startY: 0
                PathLine { x: 8; y: 8 }
                PathLine { x: 0; y: 16 }
                PathLine { x: 0; y: 0 }
            }
        }
    }
}
