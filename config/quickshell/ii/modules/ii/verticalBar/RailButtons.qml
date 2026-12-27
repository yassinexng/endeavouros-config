import QtQuick

Repeater {
    required property var modules
    property string group: 'center'
    model: Object.values(modules).filter(m => m.type === 'button' && m.version === 1 && m.enabled === true && (m.group ?? 'center') === group)
}
