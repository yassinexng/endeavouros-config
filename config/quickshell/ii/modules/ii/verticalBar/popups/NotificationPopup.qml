pragma ComponentBehavior: Bound
// Notification center and history popup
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

RailPanel {
    id: root
    visible: GlobalStates.notificationPopupOpen

    property var collapsedGroups: ({})
    readonly property var groupedNotifications: {
        if (!root.visible) return [];
        var list = Notifications.privateView ? [] : Notifications.list;
        var groups = Object.create(null);
        var groupOrder = [];
        for (var i = list.length - 1; i >= 0; i--) {
            var notif = list[i];
            if (!notif) continue;
            var app = notif.appName || Translation.tr("System");
            if (!groups[app]) {
                groups[app] = [];
                groupOrder.push(app);
            }
            groups[app].push(notif);
        }
        return groupOrder.map(app => ({
            appName: app,
            notifications: groups[app]
        }));
    }

    function hide() {
        GlobalStates.notificationPopupOpen = false;
    }

    naturalWidth: 386
    naturalHeight: Math.max(200, mainContainer.implicitHeight)
    WlrLayershell.namespace: "quickshell:notificationPopup"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: Notifications.composer?.replyWindow === root ? WlrKeyboardFocus.Exclusive
        : visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"


    onVisibleChanged: {
        if (visible) {
            GlobalFocusGrab.addDismissable(root);
            Notifications.markAllRead();
        } else {
            if (Notifications.composer?.replyWindow === root) Notifications.composer.finish(false);
            GlobalFocusGrab.removeDismissable(root);
        }
    }

    Connections {
        target: GlobalFocusGrab
        function onDismissed() {
            root.hide();
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.visible && !Notifications.composer
        onActivated: root.hide()
    }

    IpcHandler {
        target: "notificationPopup"
        function toggle(): void {
            GlobalStates.notificationPopupOpen = !GlobalStates.notificationPopupOpen;
        }
        function open(): void {
            GlobalStates.notificationPopupOpen = true;
        }
        function close(): void {
            GlobalStates.notificationPopupOpen = false;
        }
    }

    Item {
        id: popupContent
        width: 380
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        scale: root.visible ? 1.0 : 0.97
        opacity: root.visible ? 1.0 : 0.0
        transformOrigin: Item.Left
        Behavior on scale { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        Behavior on opacity { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }

        transform: Translate {
            x: root.visible ? 0 : -4
            Behavior on x { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        }

        Rectangle {
            id: mainContainer
            anchors.fill: parent
            radius: HudTokens.radiusLarge
            color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
            border.width: 1
            border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
            gradient: Gradient {
                GradientStop { position: 0.0; color: ColorUtils.applyAlpha(HudTokens.surfaceStep1, HudTokens.alpha88) }
                GradientStop { position: 1.0; color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88) }
            }
            clip: true

            implicitHeight: colContent.implicitHeight + 28

            Rectangle {
                visible: Effects.bevel
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                radius: HudTokens.radiusLarge
                color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
            }
            Rectangle {
                visible: Effects.bevel
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                radius: HudTokens.radiusLarge
                color: ColorUtils.applyAlpha(HudTokens.colBlack, HudTokens.alpha40)
            }

        ColumnLayout {
            id: colContent
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 12
            }
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                MaterialSymbol {
                    text: Notifications.silent ? "notifications_off" : "notifications"
                    iconSize: 20
                    color: Notifications.silent ? HudTokens.colCyan : HudTokens.colCyan
                }

                StyledText {
                    text: Translation.tr("Notifications")
                    font.family: Typo.header.fontFamily
                    font.pixelSize: Typo.header.pixelSize
                    font.weight: Typo.header.weight
                    color: HudTokens.colText
                }

                Rectangle {
                    visible: Notifications.list.length > 0
                    implicitWidth: countText.implicitWidth + 10
                    implicitHeight: 18
                    radius: HudTokens.radiusSmall
                    color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha40)

                    StyledText {
                        id: countText
                        anchors.centerIn: parent
                        text: String(Notifications.list.length)
                        font.family: Typo.value.fontFamily
                        font.pixelSize: Typo.label.pixelSize
                        font.features: Typo.value.features
                        font.weight: Font.Bold
                        color: HudTokens.colCyan
                    }
                }

                Item { Layout.fillWidth: true }

                RippleButton {
                    id: dndBtn
                    Accessible.name: Notifications.silent ? Translation.tr('Enable notifications') : Translation.tr('Silence notifications')
                    StyledToolTip { text: dndBtn.Accessible.name }
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: HudTokens.radiusSmall
                    colBackground: Notifications.silent ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha18) : ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha40)
                    colBackgroundHover: Notifications.silent ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25) : ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)
                    colRipple: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)

                    Rectangle {
                        anchors.fill: parent
                        radius: HudTokens.radiusSmall
                        color: "transparent"
                        border.width: Notifications.silent ? 1 : 0
                        border.color: HudTokens.colCyan
                    }

                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: Notifications.silent ? "notifications_off" : "notifications_paused"
                        iconSize: 17
                        color: Notifications.silent ? HudTokens.colCyan : HudTokens.colNeutral
                    }
                    onClicked: {
                        Notifications.silent = !Notifications.silent;
                    }
                }

                RippleButton {
                    id: clearButton
                    Accessible.name: Translation.tr('Clear all notifications')
                    StyledToolTip { text: clearButton.Accessible.name }
                    enabled: !Notifications.privateView && Notifications.list.length > 0
                    opacity: Notifications.list.length > 0 ? 1 : 0.4
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: HudTokens.radiusSmall
                    colBackground: ColorUtils.applyAlpha(HudTokens.surfaceStep3, HudTokens.alpha40)
                    colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25)
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "delete_sweep"
                        iconSize: 18
                        color: Notifications.list.length > 0 ? HudTokens.colPink : HudTokens.colMuted
                    }
                    onClicked: {
                        Notifications.discardAllNotifications();
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: Notifications.privateView || Notifications.list.length === 0 ? 120 : Math.min(480, notifListView.contentHeight)

                ColumnLayout {
                    anchors.centerIn: parent
                    visible: Notifications.privateView || Notifications.list.length === 0
                    spacing: 8

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignHCenter
                        text: "notifications_none"
                        iconSize: 36
                        color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha40)
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("No notifications")
                        font.family: Typo.title.fontFamily
                        font.pixelSize: Typo.title.pixelSize
                        font.weight: Typo.title.weight
                        color: HudTokens.colDim
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("You're all caught up")
                        font.family: Typo.label.fontFamily
                        font.pixelSize: Typo.label.pixelSize
                        color: HudTokens.colMuted
                    }
                }

                ListView {
                    id: notifListView
                    anchors.fill: parent
                    visible: !Notifications.privateView && Notifications.list.length > 0
                    clip: true
                    spacing: 8
                    boundsBehavior: Flickable.StopAtBounds

                    model: root.groupedNotifications

                    delegate: ColumnLayout {
                        id: groupItem
                        required property var modelData
                        readonly property string appName: groupItem.modelData.appName
                        readonly property var notifs: groupItem.modelData.notifications
                        readonly property bool isCollapsed: !!root.collapsedGroups[groupItem.appName]

                        width: notifListView.width
                        spacing: 4

                        MouseArea {
                            Layout.fillWidth: true
                            implicitHeight: 22
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var c = Object.assign({}, root.collapsedGroups);
                                c[groupItem.appName] = !c[groupItem.appName];
                                root.collapsedGroups = c;
                            }

                            RowLayout {
                                anchors.fill: parent
                                spacing: 6

                                MaterialSymbol {
                                    text: groupItem.isCollapsed ? "expand_more" : "expand_less"
                                    iconSize: 14
                                    color: HudTokens.colMuted
                                }

                                StyledText {
                                    text: groupItem.appName || Translation.tr("System")
                                    font.family: Typo.label.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.weight: Font.DemiBold
                                    color: HudTokens.colMuted
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    text: String(groupItem.notifs.length)
                                    font.family: Typo.mono.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.mono.features
                                    color: HudTokens.colMuted
                                }
                            }
                        }

                        ColumnLayout {
                            id: cardsCol
                            Layout.fillWidth: true
                            spacing: 6
                            clip: true
                            visible: !groupItem.isCollapsed

                            Behavior on implicitHeight {
                                NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart }
                            }

                            Repeater {
                                model: groupItem.isCollapsed ? [] : groupItem.notifs

                                delegate: Rectangle {
                                    id: notifCard
                                    required property var modelData
                                    HoverHandler { id: cardHover }
                                    TapHandler {
                                        acceptedButtons: Qt.MiddleButton
                                        enabled: !notifCard.modelData.held
                                        onTapped: Notifications.discardNotification(notifCard.modelData.notificationId)
                                    }
                                    Layout.fillWidth: true
                                    implicitHeight: cardLayout.implicitHeight + 16
                                    radius: HudTokens.radiusMedium
                                    color: HudTokens.colBackground
                                    border.width: 1
                                    border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)

                                    opacity: root.visible ? 1.0 : 0.0
                                    x: root.visible ? 0 : 20
                                    Behavior on opacity {
                                        NumberAnimation { duration: Effects.duration(80); easing.type: Easing.OutQuad }
                                    }
                                    Behavior on x {
                                        NumberAnimation { duration: Effects.duration(80); easing.type: Easing.OutQuad }
                                    }

                                    Rectangle {
                                        visible: Effects.bevel
                                        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                                        height: 1
                                        radius: HudTokens.radiusMedium
                                        color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
                                    }
                                    Rectangle {
                                        visible: Effects.bevel
                                        anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
                                        height: 1
                                        radius: HudTokens.radiusMedium
                                        color: ColorUtils.applyAlpha(HudTokens.colBlack, HudTokens.alpha40)
                                    }

                                    ColumnLayout {
                                        id: cardLayout
                                        anchors {
                                            top: parent.top
                                            left: parent.left
                                            right: parent.right
                                            margins: 10
                                        }
                                        spacing: 4

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            MaterialSymbol {
                                                text: NotificationUtils.findSuitableMaterialSymbol(notifCard.modelData.summary || "")
                                                iconSize: 14
                                                color: HudTokens.colCyan
                                            }

                                            StyledText {
                                                text: notifCard.modelData.appName || Translation.tr("System")
                                                font.family: Typo.label.fontFamily
                                                font.pixelSize: Typo.label.pixelSize
                                                font.weight: Font.Bold
                                                color: HudTokens.colViolet
                                                elide: Text.ElideRight
                                            }

                                            StyledText {
                                                text: "•"
                                                font.family: Typo.label.fontFamily
                                                font.pixelSize: Typo.label.pixelSize
                                                color: HudTokens.colMuted
                                            }

                                            StyledText {
                                                text: NotificationUtils.getFriendlyNotifTimeString(notifCard.modelData.time)
                                                font.family: Typo.mono.fontFamily
                                                font.pixelSize: Typo.label.pixelSize
                                                font.features: Typo.mono.features
                                                color: HudTokens.colMuted
                                            }

                                            Item { Layout.fillWidth: true }

                                            RippleButton {
                                                implicitWidth: 22
                                                implicitHeight: 22
                                                buttonRadius: HudTokens.radiusSmall
                                                colBackground: ColorUtils.applyAlpha(HudTokens.colSurfaceHigh, HudTokens.alpha60)
                                                colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)
                                                contentItem: MaterialSymbol {
                                                    anchors.centerIn: parent
                                                    text: "close"
                                                    iconSize: 13
                                                    color: parent.hovered ? HudTokens.colCyan : HudTokens.colText
                                                }
                                                onClicked: {
                                                    Notifications.discardNotification(notifCard.modelData.notificationId);
                                                }
                                            }
                                        }

                                        StyledText {
                                            visible: (notifCard.modelData.summary || "").length > 0
                                            TapHandler { enabled: cardReply.canWrite && !cardReply.editing; onTapped: cardReply.begin() }
                                            Layout.fillWidth: true
                                            text: notifCard.modelData.summary || ""
                                            font.family: Typo.value.fontFamily
                                            font.pixelSize: Typo.value.pixelSize
                                            font.weight: Font.DemiBold
                                            color: HudTokens.colText
                                            wrapMode: Text.Wrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                        }

                                        StyledText {
                                            visible: (notifCard.modelData.body || "").length > 0
                                            TapHandler { enabled: cardReply.canWrite && !cardReply.editing; onTapped: cardReply.begin() }
                                            Layout.fillWidth: true
                                            text: notifCard.modelData.body || ""
                                            font.family: Typo.label.fontFamily
                                            font.pixelSize: Typo.label.pixelSize
                                            color: HudTokens.colNeutral
                                            wrapMode: Text.Wrap
                                            maximumLineCount: 3
                                            elide: Text.ElideRight
                                        }

                                        MessageReply { id: cardReply; entry: notifCard.modelData; cardHovered: cardHover.hovered }
                                        RowLayout {
                                            visible: (notifCard.modelData.actions ?? []).length > 0
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Repeater {
                                                model: notifCard.modelData.actions ?? []
                                                delegate: MouseArea {
                                                    id: actionBtnArea
                                                    required property var modelData
                                                    implicitHeight: 26
                                                    Layout.fillWidth: true
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        Notifications.attemptInvokeAction(notifCard.modelData.notificationId, actionBtnArea.modelData.identifier)
                                                    }
                                                    Rectangle {
                                                        anchors.fill: parent
                                                        radius: HudTokens.radiusSmall
                                                        color: actionBtnArea.containsMouse ? ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12) : "transparent"
                                                        border.width: 1
                                                        border.color: HudTokens.colCyan
                                                        StyledText {
                                                            anchors.centerIn: parent
                                                            text: actionBtnArea.modelData.text
                                                            font.family: Typo.value.fontFamily
                                                            font.pixelSize: Typo.label.pixelSize
                                                            font.weight: Typo.value.weight
                                                            color: HudTokens.colCyan
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

        Shape {
            id: popupArrow
            visible: root.dock.dx > 0
            anchors.right: mainContainer.left
            anchors.rightMargin: -1
            rotation: 180
            anchors.verticalCenter: mainContainer.verticalCenter
            width: 8
            height: 16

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
