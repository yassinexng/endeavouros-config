import qs.services
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

/**
 * A group of notifications from the same app.
 * Similar to Android's notifications
 */
MouseArea { // Notification group area
    id: root
    property var notificationGroup
    property var notifications: notificationGroup?.notifications ?? []
    property int notificationCount: notifications.length
    property bool multipleNotifications: notificationCount > 1
    readonly property var heldReply: notifications.find(n => n.held)
    property bool expanded: false
    property bool popup: false
    property real padding: 10
    implicitHeight: background.implicitHeight

    opacity: 0
    transform: Translate {
        id: enterTrans
        x: 16
        Behavior on x {
            NumberAnimation { duration: Effects.duration(180); easing.type: Easing.OutQuad }
        }
    }
    Component.onCompleted: {
        opacity = 1;
        enterTrans.x = 0;
    }
    Behavior on opacity {
        NumberAnimation { duration: Effects.duration(180); easing.type: Easing.OutQuad }
    }

    property real dragConfirmThreshold: 70 // Drag further to discard notification
    property real dismissOvershoot: 20 // Account for gaps and bouncy animations
    property var qmlParent: root?.parent?.parent // There's something between this and the parent ListView
    property var parentDragIndex: qmlParent?.dragIndex
    property var parentDragDistance: qmlParent?.dragDistance
    property var dragIndexDiff: Math.abs(parentDragIndex - index)
    property real xOffset: dragIndexDiff == 0 ? parentDragDistance :
        Math.abs(parentDragDistance) > dragConfirmThreshold ? 0 :
        dragIndexDiff == 1 ? (parentDragDistance * 0.3) :
        dragIndexDiff == 2 ? (parentDragDistance * 0.1) : 0

    function destroyWithAnimation(left = false) {
        if (root.qmlParent) root.qmlParent.resetDrag()
        background.anchors.leftMargin = background.anchors.leftMargin; // Break binding
        destroyAnimation.left = left;
        destroyAnimation.running = true;
    }

    hoverEnabled: true
    onContainsMouseChanged: {
        if (!root.popup) return;
        if (root.containsMouse) root.notifications.forEach(notif => {
            Notifications.cancelTimeout(notif.notificationId);
        });
        else root.notifications.forEach(notif => {
            Notifications.timeoutNotification(notif.notificationId);
        });
    }

    SequentialAnimation { // Drag finish animation
        id: destroyAnimation
        property bool left: true
        running: false

        NumberAnimation {
            target: background.anchors
            property: "leftMargin"
            to: (root.width + root.dismissOvershoot) * (destroyAnimation.left ? -1 : 1)
            duration: Effects.duration(140)
            easing.type: Easing.OutQuad
        }
        onFinished: () => {
            root.notifications.forEach((notif) => {
                Qt.callLater(() => {
                    Notifications.discardNotification(notif.notificationId);
                });
            });
        }
    }

    function toggleExpanded() {
        if (expanded) implicitHeightAnim.enabled = true;
        else implicitHeightAnim.enabled = false;
        root.expanded = !root.expanded;
    }

    DragManager { // Drag manager
        id: dragManager
        anchors.fill: parent
        interactive: !expanded
        automaticallyReset: false
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onPressed: {
            if (mouse.button === Qt.RightButton)
                root.toggleExpanded();
        }

        onClicked: (mouse) => {
            if (mouse.button === Qt.MiddleButton)
                root.destroyWithAnimation();
        }

        onDraggingChanged: () => {
            if (dragging && root.qmlParent) {
                root.qmlParent.dragIndex = root.index ?? root.parent.children.indexOf(root);
            }
        }

        onDragDiffXChanged: () => {
            if (root.qmlParent) root.qmlParent.dragDistance = dragDiffX;
        }

        onDragReleased: (diffX, diffY) => {
            if (Math.abs(diffX) > root.dragConfirmThreshold)
                root.destroyWithAnimation(diffX < 0);
            else
                dragManager.resetDrag();
        }
    }

    StyledRectangularShadow {
        target: background
        visible: popup
    }
    Rectangle { // Background of the notification
        id: background
        anchors.left: parent.left
        width: parent.width
        color: popup ? ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88) : Appearance.colors.colLayer2
        radius: HudTokens.radiusMedium
        border.width: popup ? 1 : 0
        border.color: (root.notifications.some(n => n.urgency === NotificationUrgency.Critical.toString()) ? HudTokens.colPink : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25))
        anchors.leftMargin: root.xOffset

        Behavior on anchors.leftMargin {
            enabled: !dragManager.dragging
            NumberAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }

        clip: true
        implicitHeight: root.expanded || root.heldReply ?
            row.implicitHeight + padding * 2 :
            Math.min(260, row.implicitHeight + padding * 2)

        // Top inner bevel
        Rectangle {
            visible: Effects.bevel
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: HudTokens.radiusMedium
            color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
        }
        // Bottom inner bevel
        Rectangle {
            visible: Effects.bevel
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: HudTokens.radiusMedium
            color: ColorUtils.applyAlpha(HudTokens.colBlack, HudTokens.alpha40)
        }

        Behavior on implicitHeight {
            id: implicitHeightAnim
            NumberAnimation {
                duration: Effects.duration(160)
                easing.type: Easing.OutQuart
            }
        }

        RowLayout { // Left column for icon, right column for content
            id: row
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: root.padding
            spacing: 10

            NotificationAppIcon { // Icons
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: false
                image: root?.multipleNotifications ? "" : notificationGroup?.notifications[0]?.image ?? ""
                appIcon: root.notificationGroup?.appIcon ?? ""
                appName: root.notificationGroup?.appName ?? ""
                body: root.notificationGroup?.notifications[root.notificationCount - 1]?.body ?? ""
                summary: root.notificationGroup?.notifications[root.notificationCount - 1]?.summary
                urgency: root.notifications.some(n => n.urgency === NotificationUrgency.Critical.toString()) ?
                    NotificationUrgency.Critical : NotificationUrgency.Normal
            }

            ColumnLayout { // Content
                Layout.fillWidth: true
                spacing: expanded ? (root.multipleNotifications ?
                    (notificationGroup?.notifications[root.notificationCount - 1].image != "") ? 35 :
                    5 : 0) : 0
                // spacing: 00
                Behavior on spacing {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                Item { // App name (or summary when there's only 1 notif) and time
                    id: topRow
                    // spacing: 0
                    Layout.fillWidth: true
                    property real fontSize: Appearance.font.pixelSize.smaller
                    property bool showAppName: root.multipleNotifications
                    implicitHeight: Math.max(topTextRow.implicitHeight, expandButton.implicitHeight)

                    RowLayout {
                        id: topTextRow
                        anchors.left: parent.left
                        anchors.right: expandButton.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5
                        MouseArea {
                            Layout.fillWidth: true
                            implicitHeight: appName.implicitHeight
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true

                            StyledText {
                                id: appName
                                anchors.fill: parent
                                elide: Text.ElideRight
                                text: (topRow.showAppName ?
                                    NotificationUtils.cleanAppName(notificationGroup?.appName) :
                                    (notificationGroup?.notifications[0]?.summary || NotificationUtils.cleanAppName(notificationGroup?.appName))) || ""
                                font.pixelSize: topRow.showAppName ?
                                    topRow.fontSize :
                                    Appearance.font.pixelSize.small
                                font.weight: topRow.showAppName ? Font.Normal : Font.DemiBold
                                color: parent.containsMouse ? HudTokens.colCyan : (topRow.showAppName ?
                                    Appearance.colors.colSubtext :
                                    Appearance.colors.colOnLayer2)
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }

                            onClicked: {
                                Quickshell.execDetached(["bash", "-c", 'grim -g "$(slurp)" - | wl-copy']);
                            }
                        }
                        StyledText {
                            id: timeText
                            // Layout.fillWidth: true
                            Layout.rightMargin: 10
                            horizontalAlignment: Text.AlignLeft
                            text: NotificationUtils.getFriendlyNotifTimeString(notificationGroup?.time)
                            font.pixelSize: topRow.fontSize
                            color: Appearance.colors.colSubtext
                        }
                    }
                    NotificationGroupExpandButton {
                        id: expandButton
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        count: root.notificationCount
                        expanded: root.expanded
                        fontSize: topRow.fontSize
                        onClicked: { root.toggleExpanded() }
                        altAction: () => { root.toggleExpanded() }

                        StyledToolTip {
                            text: Translation.tr("Tip: right-clicking a group\nalso expands it")
                        }
                    }
                }

                StyledListView { // Notification body (expanded)
                    id: notificationsColumn
                    implicitHeight: contentHeight
                    Layout.fillWidth: true
                    spacing: expanded ? 5 : 3
                    // clip: true
                    interactive: false
                    Behavior on spacing {
                        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                    }
                    model: ScriptModel {
                        values: {
                            if (root.expanded) return root.notifications.slice().reverse();
                            const recent = root.notifications.slice(-2).reverse();
                            // A new arrival must not evict the editor or its Sent feedback.
                            if (root.heldReply && !recent.includes(root.heldReply)) recent[1] = root.heldReply;
                            return recent;
                        }
                    }
                    delegate: NotificationItem {
                        required property int index
                        required property var modelData
                        notificationObject: Notifications.notifToJSON(modelData) ?? ({summary: "", image: "", body: "", appName: "", urgency: 1, actions: []})
                        liveEntry: modelData
                        expanded: root.expanded
                        onlyNotification: (root.notificationCount === 1)
                        opacity: (!modelData.held && !root.expanded && index == 1 && root.notificationCount > 2) ? 0.5 : 1
                        visible: root.expanded || (index < 2)
                        anchors.left: parent?.left
                        anchors.right: parent?.right
                    }
                }

            }
        }
    }
}
