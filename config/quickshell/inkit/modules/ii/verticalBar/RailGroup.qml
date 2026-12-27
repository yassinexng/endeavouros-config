import QtQuick

Grid {
    required property bool horizontal
    // Fix one axis only; Grid sizes the other, so items can move in without a mismatch
    columns: horizontal ? -1 : 1
    rows: horizontal ? 1 : -1
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter
    readonly property real length: horizontal ? width : height
}
