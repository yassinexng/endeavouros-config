import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import qs.modules.common
import "../../../common/InkPlacement.js" as Placement

PanelWindow {
    id: panel
    default property alias contents: canvas.data
    required property int naturalWidth
    required property real naturalHeight
    property bool atEnd: false
    property bool atStart: false
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    readonly property var dock: HudTokens.placement(screen)
    readonly property var metrics: Placement.panelSize(dock, naturalWidth, naturalHeight)
    exclusiveZone: 0
    implicitWidth: metrics.width
    implicitHeight: metrics.height
    anchors {
        left: panel.dock.dx > 0 || (panel.dock.horizontal && panel.atStart)
        right: panel.dock.dx < 0 || (panel.dock.horizontal && panel.atEnd)
        top: panel.dock.dy > 0 || (!panel.dock.horizontal && panel.atStart)
        bottom: panel.dock.dy < 0 || (!panel.dock.horizontal && panel.atEnd)
    }
    margins {
        left: panel.anchors.left ? panel.dock.gap : 0
        right: panel.anchors.right ? panel.dock.gap : 0
        top: panel.anchors.top ? panel.dock.gap : 0
        bottom: panel.anchors.bottom ? panel.dock.gap : 0
    }
    Flickable {
        anchors.fill: parent
        contentHeight: panel.metrics.contentHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        Item {
            id: canvas
            width: panel.naturalWidth
            height: panel.naturalHeight
            scale: panel.metrics.fit
            transformOrigin: Item.TopLeft
        }
    }
}
