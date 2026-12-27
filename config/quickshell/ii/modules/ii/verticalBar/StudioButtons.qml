import QtQuick
import qs
import qs.modules.common

RailButtons {
    id: root
    required property var popupActions
    modules: Config.modules
    delegate: RailControl {
        required property var modelData
        label: modelData.label
        glyph: modelData.icon
        selected: modelData.action === "wifi" ? GlobalStates.wifiPopupOpen : GlobalStates.bluetoothPopupOpen
        onActivate: root.popupActions[modelData.action]()
        secondaryAction: () => {
            if (modelData.secondary === 'bluetooth') root.popupActions.bluetooth()
            else GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen
        }
    }
}
