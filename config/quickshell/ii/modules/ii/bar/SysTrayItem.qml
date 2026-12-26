pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Qt5Compat.GraphicalEffects
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

MouseArea {
    id: root
    required property SystemTrayItem item
    property bool targetMenuOpen: false

    signal menuOpened(qsWindow: var)
    signal menuClosed()

    hoverEnabled: true
    implicitWidth: 24
    implicitHeight: 24

    // Outer soft glow on hover
    Rectangle {
        anchors.centerIn: parent
        width: 24
        height: 24
        radius: HudTokens.radiusSmall
        color: "transparent"
        border.width: 1
        border.color: HudTokens.colCyan
        opacity: (root.containsMouse && Effects.glow) ? 0.35 : 0
        visible: Effects.glow
        Behavior on opacity { NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart } }
    }

    // Smooth GPU-composited hover micro-motion
    transform: [
        Scale {
            origin.x: 12
            origin.y: 12
            xScale: (root.containsMouse && !Effects.animationsDisabled) ? 1.04 : 1.0
            yScale: (root.containsMouse && !Effects.animationsDisabled) ? 1.04 : 1.0
            Behavior on xScale { NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart } }
            Behavior on yScale { NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart } }
        },
        Translate {
            y: (root.containsMouse && !Effects.animationsDisabled) ? -1 : 0
            Behavior on y { NumberAnimation { duration: Effects.duration(120); easing.type: Easing.OutQuart } }
        }
    ]

    onPressed: (event) => {
        switch (event.button) {
        case Qt.LeftButton:
            item.activate();
            break;
        case Qt.RightButton:
            if (item.hasMenu)
                if (menu.active && menu.item && typeof menu.item.close === "function")
                    menu.item.close();
                else
                    menu.open();
            break;
        }
        event.accepted = true;
    }
    onEntered: {
        tooltip.text = TrayService.getTooltipForItem(root.item);
    }

    Loader {
        id: menu
        function open() {
            menu.active = true;
        }
        active: false
        sourceComponent: SysTrayMenu {
            Component.onCompleted: this.open();
            trayItemMenuHandle: root.item.menu
            trayItemId: root.item.id
            anchor {
                window: root.QsWindow.window
                item: root
                gravity: Config.options.bar.vertical
                    ? (Config.options.bar.bottom ? Edges.Left : Edges.Right)
                    : (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
                edges: Config.options.bar.vertical
                    ? (Config.options.bar.bottom ? Edges.Left : Edges.Right)
                    : (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
            }
            onMenuOpened: (window) => root.menuOpened(window);
            onMenuClosed: {
                root.menuClosed();
                menu.active = false;
            }
        }
    }

    IconImage {
        id: trayIcon
        visible: !Config.options.tray.monochromeIcons
        source: root.item.icon
        anchors.centerIn: parent
        width: 20
        height: 20
    }

    Loader {
        active: Config.options.tray.monochromeIcons
        anchors.fill: trayIcon
        sourceComponent: Item {
            Desaturate {
                id: desaturatedIcon
                visible: false // There's already color overlay
                anchors.fill: parent
                source: trayIcon
                desaturation: 0.8 // 1.0 means fully grayscale
            }
            ColorOverlay {
                anchors.fill: desaturatedIcon
                source: desaturatedIcon
                color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.9)
            }
        }
    }

    PopupToolTip {
        id: tooltip
        extraVisibleCondition: root.containsMouse
        alternativeVisibleCondition: extraVisibleCondition
        anchorEdges: (!Config.options.bar.bottom && !Config.options.bar.vertical) ? Edges.Bottom : Edges.Top
    }

}
