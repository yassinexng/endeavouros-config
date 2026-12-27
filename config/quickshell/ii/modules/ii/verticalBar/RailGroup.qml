import QtQuick

Grid {
    required property bool horizontal
    columns: horizontal ? Math.max(1, children.length) : 1
    rows: horizontal ? 1 : Math.max(1, children.length)
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter
    readonly property real length: horizontal ? width : height
}
