pragma ComponentBehavior: Bound

import Qt.labs.synchronizer
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import Quickshell

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item { // Wrapper
    id: root

    readonly property string xdgConfigHome: Directories.config
    property bool workspaceMode: false

    property string searchingText: LauncherSearch.query
    property bool showResults: searchingText != ""
    implicitWidth: searchWidgetContent.implicitWidth + Appearance.sizes.elevationMargin * 2
    implicitHeight: searchWidgetContent.implicitHeight + Appearance.sizes.elevationMargin * 2

    function focusFirstItem() {
        if (!GlobalStates.overviewOpen || !root.showResults || !appResults.count)
            return;
        appResults.cancelFlick();
        appResults.forceLayout();
        appResults.currentIndex = 0;
        appResults.positionViewAtBeginning();
    }

    function focusSearchInput() {
        searchBar.forceFocus();
    }

    function disableExpandAnimation() {
        searchBar.animateWidth = false;
    }

    function cancelSearch() {
        searchBar.searchInput.clear();
        LauncherSearch.query = "";
        searchBar.animateWidth = true;
    }

    function setSearchingText(text) {
        searchBar.searchInput.text = text;
        LauncherSearch.query = text;
    }

    Keys.onPressed: event => {
        // Prevent Esc and Backspace from registering
        if (event.key === Qt.Key_Escape)
            return;

        // Handle Backspace: focus and delete character if not focused
        if (event.key === Qt.Key_Backspace) {
            if (!searchBar.searchInput.activeFocus) {
                root.focusSearchInput();
                if (event.modifiers & Qt.ControlModifier) {
                    // Delete word before cursor
                    let text = searchBar.searchInput.text;
                    let pos = searchBar.searchInput.cursorPosition;
                    if (pos > 0) {
                        // Find the start of the previous word
                        let left = text.slice(0, pos);
                        let match = left.match(/(\s*\S+)\s*$/);
                        let deleteLen = match ? match[0].length : 1;
                        searchBar.searchInput.text = text.slice(0, pos - deleteLen) + text.slice(pos);
                        searchBar.searchInput.cursorPosition = pos - deleteLen;
                    }
                } else {
                    // Delete character before cursor if any
                    if (searchBar.searchInput.cursorPosition > 0) {
                        searchBar.searchInput.text = searchBar.searchInput.text.slice(0, searchBar.searchInput.cursorPosition - 1) + searchBar.searchInput.text.slice(searchBar.searchInput.cursorPosition);
                        searchBar.searchInput.cursorPosition -= 1;
                    }
                }
                // Always move cursor to end after programmatic edit
                searchBar.searchInput.cursorPosition = searchBar.searchInput.text.length;
                event.accepted = true;
            }
            // If already focused, let TextField handle it
            return;
        }

        // Only handle visible printable characters (ignore control chars, arrows, etc.)
        if (event.text && event.text.length === 1 && event.key !== Qt.Key_Enter && event.key !== Qt.Key_Return && event.key !== Qt.Key_Delete && event.text.charCodeAt(0) >= 0x20) // ignore control chars like Backspace, Tab, etc.
        {
            if (!searchBar.searchInput.activeFocus) {
                root.focusSearchInput();
                // Insert the character at the cursor position
                searchBar.searchInput.text = searchBar.searchInput.text.slice(0, searchBar.searchInput.cursorPosition) + event.text + searchBar.searchInput.text.slice(searchBar.searchInput.cursorPosition);
                searchBar.searchInput.cursorPosition += 1;
                event.accepted = true;
                root.focusFirstItem();
            }
        }
    }

    StyledRectangularShadow {
        target: searchWidgetContent
    }
    Rectangle { // Background
        id: searchWidgetContent
        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            topMargin: Appearance.sizes.elevationMargin
        }
        clip: true
        implicitWidth: Math.min(608, (root.QsWindow.window?.screen?.width ?? 1920) - 104)
        implicitHeight: columnLayout.implicitHeight
        radius: 24
        color: HudTokens.colBackground
        border.width: 1
        border.color: ColorUtils.applyAlpha(HudTokens.accent, 0.26)

        Behavior on implicitHeight {
            id: searchHeightBehavior
            enabled: GlobalStates.overviewOpen && root.showResults
            NumberAnimation { duration: Motion.fast; easing.type: Easing.OutCubic }
        }

        ColumnLayout {
            id: columnLayout
            width: searchWidgetContent.width
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            spacing: 0

            SearchBar {
                id: searchBar
                property real verticalPadding: 9
                onActivateFirst: {
                    const first = appResults.itemAtIndex(0)
                    if (root.showResults && first?.entryShown) first.clicked()
                }
                onMoveToResults: if (root.showResults && appResults.count) appResults.forceActiveFocus()
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 14
                Layout.topMargin: verticalPadding
                Layout.bottomMargin: verticalPadding
                Synchronizer on searchingText {
                    property alias source: root.searchingText
                }
            }

            ClippingRectangle {
                visible: Config.options.search.clockBanner && !root.showResults && !root.workspaceMode
                Layout.fillWidth: true
                Layout.preferredHeight: 112
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                Layout.bottomMargin: 12
                radius: 15
                color: HudTokens.surfaceStep2
                Image {
                    anchors.fill: parent
                    asynchronous: true
                    cache: true
                    sourceSize.width: 740
                    fillMode: Image.PreserveAspectCrop
                    source: Config.options.search.clockBanner ? Config.options.background.wallpaperPath : ""
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#ba090807" }
                        GradientStop { position: 0.67; color: "transparent" }
                    }
                }
                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: Qt.formatTime(DateTime.clock.date, "hh:mm"); font.family: "Inter"; font.pixelSize: 39; font.weight: Font.Medium; font.letterSpacing: -1; color: HudTokens.colWhite }
                    Text { text: Qt.formatDate(DateTime.clock.date, "dddd, d MMMM"); font.family: "Inter"; font.pixelSize: 13; color: HudTokens.colText }
                }
            }

            Rectangle {
                // Separator
                visible: root.showResults
                Layout.fillWidth: true
                height: 1
                color: HudTokens.surfaceStep3
            }

            ListView { // App results
                id: appResults
                visible: root.showResults
                Layout.fillWidth: true
                implicitHeight: Math.min(396, Math.max(0,appResults.contentHeight) + topMargin + bottomMargin)
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                topMargin: 10
                bottomMargin: 10
                spacing: 2
                KeyNavigation.up: searchBar
                highlightMoveDuration: 100

                onFocusChanged: if (focus) root.focusFirstItem()

                model: ScriptModel {
                    id: resultModel
                    values: GlobalStates.overviewOpen && root.showResults ? (LauncherSearch.results ?? []) : []
                    // Wait for ListView to apply all inserts/removals, including
                    // same-size replacements. LauncherSearchResult has no key.
                    onValuesChanged: Qt.callLater(root.focusFirstItem)
                }

                delegate: SearchItem {
                    id: searchItem
                    // The selectable item for each search result
                    required property var modelData
                    anchors.left: parent?.left
                    anchors.right: parent?.right
                    entry: modelData
                    query: StringUtils.cleanOnePrefix(root.searchingText, [Config.options.search.prefix.action, Config.options.search.prefix.app, Config.options.search.prefix.clipboard, Config.options.search.prefix.emojis, Config.options.search.prefix.math, Config.options.search.prefix.shellCommand, Config.options.search.prefix.webSearch])

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Tab) {
                            if (LauncherSearch.results.length === 0)
                                return;
                            const tabbedText = searchItem.modelData.name;
                            LauncherSearch.query = tabbedText;
                            searchBar.searchInput.text = tabbedText;
                            event.accepted = true;
                            root.focusSearchInput();
                        }
                    }
                }
            }
        }
    }
}
