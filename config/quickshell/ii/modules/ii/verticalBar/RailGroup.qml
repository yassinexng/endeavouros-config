import QtQuick

Grid {
    required property bool horizontal
    columns: horizontal ? -1 : 1
    rows: horizontal ? 1 : -1
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter
    readonly property real length: horizontal ? width : height
}
