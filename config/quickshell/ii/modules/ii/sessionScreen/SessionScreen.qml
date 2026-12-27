import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../../services/Palette.js" as Palette

Scope {
    id: root
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)

    Loader {
        id: sessionLoader
        active: GlobalStates.sessionOpen
        onActiveChanged: {
            if (sessionLoader.active)
                SessionWarnings.refresh();
        }

        Connections {
            target: GlobalStates
            function onScreenLockedChanged() {
                if (GlobalStates.screenLocked) {
                    GlobalStates.sessionOpen = false;
                }
            }
        }

        sourceComponent: PanelWindow { // Session menu
            id: sessionRoot
            visible: sessionLoader.active
            property string subtitle
            property bool advanced: false
            function preview(label) {
                const message = Palette.preview(Quickshell.env('INK_SESSION_ACTIONS'), label)
                if (message) subtitle = message
                return !!message
            }
            property string confirmAction: ""
            function confirmed(key, label) {
                if (confirmAction === key) return true
                confirmAction = key
                subtitle = Translation.tr('Press %1 again to confirm').arg(label)
                confirmReset.restart()
                return false
            }

            function hide() {
                GlobalStates.sessionOpen = false;
            }

            Timer {
                id: confirmReset
                interval: 4000
                onTriggered: {
                    sessionRoot.confirmAction = "";
                    sessionRoot.subtitle = "";
                }
            }

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:session"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: 'transparent'
            Rectangle {
                anchors.fill: parent
                color: HudTokens.surfaceStep1
                radius: HudTokens.radiusLarge
                border.color: HudTokens.edge
            }

            readonly property var dock: HudTokens.placement(screen)
            anchors {
                top: dock.dy > 0
                bottom: dock.dy < 0
                left: dock.dx > 0
                right: dock.dx < 0
            }
            margins {
                left: dock.zone + dock.gap
                right: dock.zone + dock.gap
                top: dock.zone + dock.gap
                bottom: dock.zone + dock.gap
            }

            screen: root.focusedScreen ?? Quickshell.screens[0]
            implicitWidth: Math.max(contentColumn.implicitWidth, warnings.implicitWidth) + 48
            implicitHeight: contentColumn.implicitHeight + warnings.implicitHeight + 64

            MouseArea {
                id: sessionMouseArea
                anchors.fill: parent
                onClicked: {
                    sessionRoot.hide();
                }
            }

            ColumnLayout { // Content column
                id: contentColumn
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 24
                spacing: 16

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        sessionRoot.hide();
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4
                    StyledText {
                        // Title
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        font {
                            family: Appearance.font.family.title
                            pixelSize: Appearance.font.pixelSize.title
                            variableAxes: Appearance.font.variableAxes.title
                        }
                        color: HudTokens.colText
                        text: Translation.tr("Session")
                    }

                    StyledText {
                        // Small instruction
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: Typo.mono.pixelSize
                        color: HudTokens.colMuted
                        text: Quickshell.env('INK_SESSION_ACTIONS') === '0' ? Translation.tr('Preview') : Translation.tr('Esc to close')
                    }
                }

                GridLayout {
                    columns: 3
                    Layout.alignment: Qt.AlignHCenter
                    columnSpacing: 8
                    rowSpacing: 16

                    SessionActionButton {
                        id: sessionLock
                        visible: !sessionRoot.advanced
                        focus: sessionRoot.visible
                        buttonIcon: "lock"
                        buttonText: Translation.tr("Lock")
                        onClicked: {
                            if (sessionRoot.preview(buttonText)) return
                            Session.lock();
                            sessionRoot.hide();
                        }
                        onFocusChanged: {
                            if (focus)
                                sessionRoot.subtitle = buttonText;
                        }
                        KeyNavigation.right: sessionSleep
                        KeyNavigation.down: sessionShutdown
                    }
                    SessionActionButton {
                        id: sessionSleep
                        visible: !sessionRoot.advanced
                        buttonIcon: "dark_mode"
                        buttonText: Translation.tr("Sleep")
                        onClicked: {
                            if (sessionRoot.preview(buttonText)) return
                            Session.suspend();
                            sessionRoot.hide();
                        }
                        onFocusChanged: {
                            if (focus)
                                sessionRoot.subtitle = buttonText;
                        }
                        KeyNavigation.left: sessionLock
                        KeyNavigation.right: sessionLogout
                        KeyNavigation.down: sessionReboot
                    }
                    SessionActionButton {
                        id: sessionLogout
                        visible: !sessionRoot.advanced
                        buttonIcon: "logout"
                        buttonText: Translation.tr("Logout")
                        onClicked: {
                            if (sessionRoot.preview(buttonText)) return
                            if (!sessionRoot.confirmed('logout', buttonText)) return
                            Session.logout();
                            sessionRoot.hide();
                        }
                        onFocusChanged: {
                            if (focus)
                                sessionRoot.subtitle = buttonText;
                        }
                        KeyNavigation.left: sessionSleep
                        KeyNavigation.down: more
                    }
                    SessionActionButton {
                        id: sessionTaskManager
                        visible: sessionRoot.advanced
                        buttonIcon: "browse_activity"
                        buttonText: Translation.tr("Task Manager")
                        onClicked: {
                            if (sessionRoot.preview(buttonText)) return
                            Session.launchTaskManager();
                            sessionRoot.hide();
                        }
                        onFocusChanged: {
                            if (focus)
                                sessionRoot.subtitle = buttonText;
                        }
                        KeyNavigation.right: sessionHibernate
                        KeyNavigation.down: sessionFirmwareReboot
                    }

                    SessionActionButton {
                        id: sessionHibernate
                        visible: sessionRoot.advanced
                        buttonIcon: "downloading"
                        buttonText: Translation.tr("Hibernate")
                        onClicked: {
                            if (sessionRoot.preview(buttonText)) return
                            Session.hibernate();
                            sessionRoot.hide();
                        }
                        onFocusChanged: {
                            if (focus)
                                sessionRoot.subtitle = buttonText;
                        }
                        KeyNavigation.down: more
                        KeyNavigation.right: sessionSuspendThenHibernate
                    }
                    SessionActionButton {
                        id: sessionSuspendThenHibernate
                        visible: sessionRoot.advanced
                        buttonIcon: "schedule"
                        buttonText: Translation.tr("Suspend then hibernate")
                        onClicked: {
                            sessionRoot.confirmAction = "";
                            if (sessionRoot.preview(buttonText)) return
                            Session.suspendThenHibernate();
                            sessionRoot.hide();
                        }
                        onFocusChanged: {
                            if (focus)
                                sessionRoot.subtitle = buttonText;
                        }
                        KeyNavigation.down: more
                    }
                    SessionActionButton {
                        id: sessionShutdown
                        visible: !sessionRoot.advanced
                        buttonIcon: "power_settings_new"
                        buttonText: Translation.tr("Shutdown")
                        onClicked: {
                            if (sessionRoot.preview(buttonText)) return
                            if (!Config.options.session.confirmPowerActions) {
                                Session.poweroff();
                                sessionRoot.hide();
                                return;
                            }
                            if (sessionRoot.confirmAction === "poweroff") {
                                Session.poweroff();
                                sessionRoot.hide();
                            } else {
                                sessionRoot.confirmAction = "poweroff";
                                sessionRoot.subtitle = Translation.tr("Press Shutdown again to confirm");
                                confirmReset.restart();
                            }
                        }
                        onFocusChanged: {
                            if (focus)
                                sessionRoot.subtitle = buttonText;
                        }
                        KeyNavigation.right: sessionReboot
                        KeyNavigation.up: sessionLock
                    }
                    SessionActionButton {
                        id: sessionReboot
                        visible: !sessionRoot.advanced
                        buttonIcon: "restart_alt"
                        buttonText: Translation.tr("Reboot")
                        onClicked: {
                            if (sessionRoot.preview(buttonText)) return
                            if (!Config.options.session.confirmPowerActions) {
                                Session.reboot();
                                sessionRoot.hide();
                                return;
                            }
                            if (sessionRoot.confirmAction === "reboot") {
                                Session.reboot();
                                sessionRoot.hide();
                            } else {
                                sessionRoot.confirmAction = "reboot";
                                sessionRoot.subtitle = Translation.tr("Press Reboot again to confirm");
                                confirmReset.restart();
                            }
                        }
                        onFocusChanged: {
                            if (focus)
                                sessionRoot.subtitle = buttonText;
                        }
                        KeyNavigation.left: sessionShutdown
                        KeyNavigation.right: more
                        KeyNavigation.up: sessionSleep
                    }
                    SessionActionButton {
                        id: sessionFirmwareReboot
                        visible: sessionRoot.advanced
                        buttonIcon: "settings_applications"
                        buttonText: Translation.tr("Reboot to firmware settings")
                        onClicked: {
                            if (sessionRoot.preview(buttonText)) return
                            if (!sessionRoot.confirmed('firmware', buttonText)) return
                            Session.rebootToFirmware();
                            sessionRoot.hide();
                        }
                        onFocusChanged: {
                            if (focus)
                                sessionRoot.subtitle = buttonText;
                        }
                        KeyNavigation.up: sessionTaskManager
                        KeyNavigation.right: more
                    }
                    SessionActionButton {
                        id: more
                        buttonIcon: sessionRoot.advanced ? "arrow_back" : "more_horiz"
                        buttonText: sessionRoot.advanced ? Translation.tr("Back") : Translation.tr("More")
                        KeyNavigation.left: sessionRoot.advanced ? sessionFirmwareReboot : sessionReboot
                        KeyNavigation.up: sessionRoot.advanced ? sessionHibernate : sessionLogout
                        onClicked: {
                            sessionRoot.confirmAction = ""
                            sessionRoot.advanced = !sessionRoot.advanced
                            const first = sessionRoot.advanced ? sessionTaskManager : sessionLock
                            first.forceActiveFocus()
                        }
                    }
                }

                DescriptionLabel {
                    Layout.alignment: Qt.AlignHCenter
                    visible: text.startsWith('Preview:') || !!sessionRoot.confirmAction
                    text: sessionRoot.subtitle
                }
            }

            ColumnLayout {
                id: warnings
                anchors {
                    top: contentColumn.bottom
                    topMargin: 10
                    horizontalCenter: contentColumn.horizontalCenter
                }
                spacing: 10

                Loader {
                    Layout.alignment: Qt.AlignHCenter
                    active: SessionWarnings.downloadRunning
                    visible: active
                    sourceComponent: DescriptionLabel {
                        text: Translation.tr("Download in progress")
                        textColor: Appearance.m3colors.m3onErrorContainer
                        color: Appearance.m3colors.m3errorContainer
                    }
                }

                Loader {
                    Layout.alignment: Qt.AlignHCenter
                    active: SessionWarnings.packageManagerRunning
                    visible: active
                    sourceComponent: DescriptionLabel {
                        text: Translation.tr("Your package manager is running")
                        textColor: Appearance.m3colors.m3onErrorContainer
                        color: Appearance.m3colors.m3errorContainer
                    }
                }
            }
        }
    }

    component DescriptionLabel: Rectangle {
        id: descriptionLabel
        property string text
        property color textColor: HudTokens.colText
        color: ColorUtils.applyAlpha(HudTokens.surfaceStep2, HudTokens.alpha88)
        border.width: 1
        border.color: ColorUtils.applyAlpha(HudTokens.colViolet, HudTokens.alpha18)
        clip: true
        radius: HudTokens.radiusMedium
        implicitHeight: descriptionLabelText.implicitHeight + 16
        implicitWidth: descriptionLabelText.implicitWidth + 24

        Behavior on implicitWidth {
            NumberAnimation { duration: 140; easing.type: Easing.OutQuart }
        }

        StyledText {
            id: descriptionLabelText
            anchors.centerIn: parent
            color: descriptionLabel.textColor
            font.pixelSize: Typo.mono.pixelSize
            text: descriptionLabel.text
        }
    }

    IpcHandler {
        target: "session"

        function toggle(): void {
            GlobalStates.sessionOpen = !GlobalStates.sessionOpen;
        }

        function close(): void {
            GlobalStates.sessionOpen = false;
        }

        function open(): void {
            GlobalStates.sessionOpen = true;
        }
    }

    GlobalShortcut {
        name: "sessionToggle"
        description: "Toggles session screen on press"

        onPressed: {
            GlobalStates.sessionOpen = !GlobalStates.sessionOpen;
        }
    }

    GlobalShortcut {
        name: "sessionOpen"
        description: "Opens session screen on press"

        onPressed: {
            GlobalStates.sessionOpen = true;
        }
    }

    GlobalShortcut {
        name: "sessionClose"
        description: "Closes session screen on press"

        onPressed: {
            GlobalStates.sessionOpen = false;
        }
    }
}
