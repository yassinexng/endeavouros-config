pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../modules/ii/verticalBar" as Rail

TestCase {
    id: testCase
    name: "RailButtons"
    property int released: 0
    Rail.RailButtons {
        id: buttons
        modules: ({})
        delegate: Item {
            required property var modelData
            function activate() { return modelData.action }
            Component.onDestruction: testCase.released++
        }
    }
    function test_move() {
        buttons.modules = {network: {type: 'button', version: 1, enabled: true, group: 'end', action: 'wifi'}}
        compare(buttons.count, 0)
        buttons.group = 'end'
        compare(buttons.itemAt(0).activate(), 'wifi')
        buttons.group = 'center'
        compare(buttons.count, 0)
    }
    function test_remove() {
        const first = {type: 'button', version: 1, enabled: true, action: 'wifi'}
        const second = {type: 'button', version: 1, enabled: true, action: 'bluetooth'}
        buttons.modules = {first, second}
        compare(buttons.count, 2)
        const removed = buttons.itemAt(0)
        compare(removed.activate(), 'wifi')
        buttons.modules = {second}
        tryVerify(() => testCase.released > 0 && !Qt.isQtObject(removed))
        compare(buttons.itemAt(0).activate(), 'bluetooth')
        buttons.modules = {second: {type: 'button', version: 1, enabled: false}}
        compare(buttons.count, 0)
    }
}
