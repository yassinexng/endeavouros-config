// Calendar and clock view popup
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

PanelWindow {
    id: root
    visible: GlobalStates.calendarPopupOpen

    function hide() {
        GlobalStates.calendarPopupOpen = false;
    }

    exclusiveZone: 0
    implicitWidth: 366
    implicitHeight: Math.min(540, mainContainer.implicitHeight)
    WlrLayershell.namespace: "quickshell:calendarPopup"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    anchors {
        left: true
    }
    margins {
        left: 4
    }

    onVisibleChanged: {
        if (visible) {
            monthShift = 0;
            GlobalFocusGrab.addDismissable(root);
        } else {
            GlobalFocusGrab.removeDismissable(root);
        }
    }

    Connections {
        target: GlobalFocusGrab
        function onDismissed() {
            root.hide();
        }
    }

    Item {
        anchors.fill: parent
        focus: root.visible
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.hide();
            }
        }
    }

    IpcHandler {
        target: "calendarPopup"
        function toggle() {
            GlobalStates.calendarPopupOpen = !GlobalStates.calendarPopupOpen;
        }
        function open() {
            GlobalStates.calendarPopupOpen = true;
        }
        function close() {
            GlobalStates.calendarPopupOpen = false;
        }
    }

    property int monthShift: 0
    property int selectedDay: -1
    property int selectedMonth: -1

    onMonthShiftChanged: {
        if (!Effects.animationsDisabled) {
            monthCrossFade.restart();
        }
    }

    SequentialAnimation {
        id: monthCrossFade
        NumberAnimation { target: calendarGrid; property: "opacity"; to: 0.2; duration: Effects.duration(70); easing.type: Easing.OutQuad }
        NumberAnimation { target: calendarGrid; property: "opacity"; to: 1.0; duration: Effects.duration(70); easing.type: Easing.InQuad }
    }

    readonly property var now: new Date()
    readonly property var viewingDate: {
        var d = new Date(now.getFullYear(), now.getMonth() + monthShift, 1);
        return d;
    }

    function getIsoWeek(date) {
        var d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
        d.setUTCDate(d.getUTCDate() + 4 - (d.getUTCDay() || 7));
        var yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
        return Math.ceil((((d - yearStart) / 86400000) + 1) / 7);
    }

    function generateMonthWeeks() {
        var weeks = [];
        var firstDayOfMonth = new Date(viewingDate.getFullYear(), viewingDate.getMonth(), 1);
        var dayOfWeek = (firstDayOfMonth.getDay() + 6) % 7;
        var startDate = new Date(firstDayOfMonth);
        startDate.setDate(firstDayOfMonth.getDate() - dayOfWeek);

        for (var w = 0; w < 6; w++) {
            var weekDays = [];
            var weekStartDate = new Date(startDate);
            weekStartDate.setDate(startDate.getDate() + w * 7);
            var weekNum = getIsoWeek(weekStartDate);

            for (var d = 0; d < 7; d++) {
                var cellDate = new Date(startDate);
                cellDate.setDate(startDate.getDate() + w * 7 + d);
                var isToday = cellDate.getDate() === now.getDate() &&
                              cellDate.getMonth() === now.getMonth() &&
                              cellDate.getFullYear() === now.getFullYear();
                var inMonth = cellDate.getMonth() === viewingDate.getMonth();

                weekDays.push({
                    day: cellDate.getDate(),
                    isToday: isToday,
                    inMonth: inMonth
                });
            }

            weeks.push({
                weekNumber: weekNum,
                days: weekDays
            });
        }
        return weeks;
    }

    readonly property var calendarWeeks: generateMonthWeeks()

    Item {
        id: popupContent
        width: 360
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        scale: root.visible ? 1.0 : 0.97
        opacity: root.visible ? 1.0 : 0.0
        transformOrigin: Item.Left
        Behavior on scale { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        Behavior on opacity { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }

        transform: Translate {
            x: root.visible ? 0 : -4
            Behavior on x { NumberAnimation { duration: Effects.duration(75); easing.type: Easing.OutQuart } }
        }

        Rectangle {
            id: mainContainer
            anchors.fill: parent
            radius: HudTokens.radiusLarge
            color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
            border.width: 1
            border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
            gradient: Gradient {
                GradientStop { position: 0.0; color: ColorUtils.applyAlpha(HudTokens.surfaceStep1, HudTokens.alpha88) }
                GradientStop { position: 1.0; color: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88) }
            }
            clip: true

            implicitHeight: colContent.implicitHeight + 28

            Rectangle {
                visible: Effects.bevel
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                radius: HudTokens.radiusLarge
                color: ColorUtils.applyAlpha(HudTokens.colWhite, HudTokens.alpha8)
            }
            Rectangle {
                visible: Effects.bevel
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                radius: HudTokens.radiusLarge
                color: ColorUtils.applyAlpha(HudTokens.colBlack, HudTokens.alpha40)
            }

        ColumnLayout {
            id: colContent
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 12
            }
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                StyledText {
                    text: DateTime.time
                    font.family: Typo.display.fontFamily
                    font.pixelSize: Typo.display.pixelSize
                    font.features: Typo.display.features
                    font.weight: Typo.display.weight
                    color: HudTokens.colText
                }

                StyledText {
                    text: DateTime.longDate
                    font.family: Typo.value.fontFamily
                    font.pixelSize: Typo.value.pixelSize
                    font.weight: Typo.value.weight
                    color: HudTokens.colCyan
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                RippleButton {
                    id: prevMonthBtn
                    implicitWidth: 24
                    implicitHeight: 24
                    buttonRadius: HudTokens.radiusSmall
                    colBackground: "transparent"
                    colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "chevron_left"
                        iconSize: 18
                        color: prevMonthBtn.hovered ? HudTokens.colCyan : HudTokens.colNeutral
                    }
                    onClicked: root.monthShift--
                }

                RippleButton {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    buttonRadius: HudTokens.radiusSmall
                    colBackground: root.monthShift === 0 ? "transparent" : ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha12)
                    colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)
                    contentItem: StyledText {
                        anchors.centerIn: parent
                        text: DateTime.english.toString(root.viewingDate, "MMMM yyyy")
                        font.family: Typo.title.fontFamily
                        font.pixelSize: Typo.title.pixelSize
                        font.weight: Typo.title.weight
                        color: root.monthShift === 0 ? HudTokens.colText : HudTokens.colCyan
                    }
                    onClicked: root.monthShift = 0
                }

                RippleButton {
                    id: nextMonthBtn
                    implicitWidth: 24
                    implicitHeight: 24
                    buttonRadius: HudTokens.radiusSmall
                    colBackground: "transparent"
                    colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "chevron_right"
                        iconSize: 18
                        color: nextMonthBtn.hovered ? HudTokens.colCyan : HudTokens.colNeutral
                    }
                    onClicked: root.monthShift++
                }
            }

            ColumnLayout {
                id: calendarGrid
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    StyledText {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "Wk"
                        font.family: Typo.label.fontFamily
                        font.pixelSize: Typo.label.pixelSize
                        font.weight: Font.Bold
                        color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha60)
                    }

                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                        delegate: StyledText {
                            required property string modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            font.family: Typo.label.fontFamily
                            font.pixelSize: Typo.label.pixelSize
                            font.weight: Font.Bold
                            color: HudTokens.colMuted
                        }
                    }
                }

                Repeater {
                    model: root.calendarWeeks
                    delegate: RowLayout {
                        id: weekRow
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 4

                        Rectangle {
                            implicitWidth: 32
                            implicitHeight: 32
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            radius: HudTokens.radiusSmall
                            color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha40)
                            border.width: 1
                            border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha12)

                            StyledText {
                                anchors.centerIn: parent
                                text: weekRow.modelData.weekNumber
                                font.family: Typo.mono.fontFamily
                                font.pixelSize: Typo.label.pixelSize
                                font.features: Typo.mono.features
                                color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha88)
                            }
                        }

                        Repeater {
                            model: weekRow.modelData.days
                            delegate: Rectangle {
                                id: dayCell
                                required property var modelData
                                readonly property bool isSelected: root.selectedDay === dayCell.modelData.day && root.selectedMonth === root.viewingDate.getMonth() && dayCell.modelData.inMonth

                                Layout.fillWidth: true
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                implicitWidth: 32
                                implicitHeight: 32
                                radius: HudTokens.radiusSmall
                                color: modelData.isToday
                                    ? HudTokens.colCyan
                                    : (cellMouse.containsMouse ? HudTokens.surfaceStep2 : "transparent")
                                border.width: (dayCell.isSelected || modelData.isToday) ? 1 : 0
                                border.color: dayCell.isSelected ? HudTokens.colViolet : (modelData.isToday ? HudTokens.colViolet : "transparent")

                                Rectangle {
                                    visible: Effects.glow && dayCell.modelData.isToday
                                    anchors.centerIn: parent
                                    width: parent.width + 4
                                    height: parent.height + 4
                                    radius: HudTokens.radiusMedium
                                    color: ColorUtils.applyAlpha(HudTokens.colCyan, HudTokens.alpha25)
                                    z: -1
                                }

                                MouseArea {
                                    id: cellMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (dayCell.modelData.inMonth) {
                                            root.selectedDay = dayCell.modelData.day;
                                            root.selectedMonth = root.viewingDate.getMonth();
                                        }
                                    }
                                }

                                StyledText {
                                    anchors.centerIn: parent
                                    text: dayCell.modelData.day
                                    font.family: Typo.value.fontFamily
                                    font.pixelSize: Typo.label.pixelSize
                                    font.features: Typo.value.features
                                    font.weight: dayCell.modelData.isToday ? Font.Bold : Font.Normal
                                    color: dayCell.modelData.isToday
                                        ? HudTokens.colBackground
                                        : (dayCell.modelData.inMonth ? HudTokens.colText : HudTokens.colMuted)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

        Shape {
            id: popupArrow
            anchors.right: mainContainer.left
            anchors.rightMargin: -1
            rotation: 180
            anchors.verticalCenter: mainContainer.verticalCenter
            width: 8
            height: 16

            ShapePath {
                strokeWidth: 1.0
                strokeColor: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha25)
                fillColor: ColorUtils.applyAlpha(HudTokens.colBackground, HudTokens.alpha88)
                startX: 0; startY: 0
                PathLine { x: 8; y: 8 }
                PathLine { x: 0; y: 16 }
                PathLine { x: 0; y: 0 }
            }
        }
    }
}
