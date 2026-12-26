import qs.services
import QtQuick
import qs.modules.ii.onScreenDisplay

OsdStatusIndicator {
    icon: "keyboard"
    name: Translation.tr("Keyboard Layout")
    valueText: HyprlandXkb.currentLayoutName || HyprlandXkb.currentLayoutCode
}
