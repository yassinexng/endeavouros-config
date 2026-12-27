import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: notificationPopup

    PanelWindow {
        id: root
        visible: (Notifications.popupList.length > 0) && !GlobalStates.screenLocked
        screen: Quickshell.screens.find(s => (Config.options.notifications?.forceMonitor?.enable ?? Config.options.notifications?.monitor?.enable) ? s.name === (Config.options.notifications?.forceMonitor?.name ?? Config.options.notifications?.monitor?.name) : s.name === Hyprland.focusedMonitor?.name) ?? null

        WlrLayershell.namespace: "quickshell:notificationPopup"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Notifications.composer?.replyWindow === root ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusiveZone: 0

        readonly property var dock: Config.options.bar.vertical ? HudTokens.placement(screen) : null
        anchors {
            top: dock ? dock.dy > 0 : !Config.options.bar.bottom
            left: dock ? dock.dx > 0 : false
            right: !dock || dock.dx < 0
            bottom: dock ? dock.dy < 0 : Config.options.bar.bottom
        }
        margins {
            top: dock ? dock.gap : Config.options.bar.bottom ? 0 : Appearance.sizes.barHeight
            bottom: dock ? dock.gap : Config.options.bar.bottom ? Appearance.sizes.barHeight : 0
            left: dock ? dock.gap : 0
            right: dock ? dock.gap : 0
        }

        mask: Region {
            item: listview.contentItem
        }

        color: "transparent"
        implicitWidth: Math.min(Appearance.sizes.notificationPopupWidth, (screen?.width ?? 640) - 32)
        implicitHeight: Math.max(1, Math.min(listview.contentHeight + 12, (screen?.height ?? 800) * 0.8))

        NotificationListView {
            id: listview
            anchors {
                top: parent.top
                bottom: parent.bottom
                right: parent.right
                rightMargin: 4
                topMargin: 4
            }
            implicitWidth: parent.width - Appearance.sizes.elevationMargin * 2
            popup: true
            verticalLayoutDirection: root.anchors.bottom ? ListView.BottomToTop : ListView.TopToBottom
        }
    }
}
