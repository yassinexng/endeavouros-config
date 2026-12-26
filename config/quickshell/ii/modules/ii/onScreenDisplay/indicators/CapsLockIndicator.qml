import qs
import qs.services
import QtQuick
import qs.modules.ii.onScreenDisplay

OsdStatusIndicator {
    icon: "keyboard_capslock"
    name: Translation.tr("Caps Lock")
    valueText: GlobalStates.capsLock ? Translation.tr("On") : Translation.tr("Off")
}
