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
        exclusiveZone: 0

        anchors {
            top: !Config.options.bar.bottom
            right: true
            bottom: Config.options.bar.bottom
        }
        margins {
            top: Config.options.bar.bottom ? 0 : Appearance.sizes.barHeight
            bottom: Config.options.bar.bottom ? Appearance.sizes.barHeight : 0
            right: Config.options.bar.vertical ? Appearance.sizes.verticalBarWidth : 0
        }

        mask: Region {
            item: listview.contentItem
        }

        color: "transparent"
        implicitWidth: Appearance.sizes.notificationPopupWidth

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
        }
    }
}
