import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower

Scope {
    id: root
    property string protectionMessage: ""
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)

    property string currentIndicator: "volume"
    property var indicators: [
        {
            id: "volume",
            sourceUrl: "indicators/VolumeIndicator.qml"
        },
        {
            id: "brightness",
            sourceUrl: "indicators/BrightnessIndicator.qml"
        },
        {
            id: "gamma",
            sourceUrl: "indicators/GammaIndicator.qml"
        },
        {
            id: "mic",
            sourceUrl: "indicators/MicIndicator.qml"
        },
        {
            id: "capsLock",
            sourceUrl: "indicators/CapsLockIndicator.qml"
        },
        {
            id: "powerProfile",
            sourceUrl: "indicators/PowerProfileIndicator.qml"
        },
        {
            id: "layout",
            sourceUrl: "indicators/LayoutIndicator.qml"
        },
    ]

    function triggerOsd() {
        GlobalStates.osdVolumeOpen = true;
        osdTimeout.restart();
    }

    Timer {
        id: osdTimeout
        interval: root.currentIndicator === 'capsLock' ? Math.min(600, Config.options.osd.timeout) : root.currentIndicator === "volume" || root.currentIndicator === "brightness"
            ? Config.options.osd.timeout : Math.min(1000, Config.options.osd.timeout)
        repeat: false
        running: false
        onTriggered: {
            GlobalStates.osdVolumeOpen = false;
            root.protectionMessage = "";
        }
    }

    Connections {
        target: Brightness
        function onBrightnessChanged() {
            root.protectionMessage = "";
            root.currentIndicator = "brightness";
            root.triggerOsd();
        }
    }

    Connections {
        target: Hyprsunset
        function onGammaChangeAttempt() {
            root.protectionMessage = "";
            root.currentIndicator = "gamma";
            root.triggerOsd();
        }
    }

    Connections {
        // Listen to volume changes
        target: Audio.sink?.audio ?? null
        function onVolumeChanged() {
            if (!Audio.ready)
                return;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
        function onMutedChanged() {
            if (!Audio.ready)
                return;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
    }

    Connections {
        // Listen to protection triggers
        target: Audio
        function onSinkProtectionTriggered(reason) {
            root.protectionMessage = reason;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
    }

    Connections {
        target: Audio.source?.audio ?? null
        function onMutedChanged() {
            root.protectionMessage = "";
            root.currentIndicator = "mic";
            root.triggerOsd();
        }
    }

    Connections {
        target: HyprlandXkb
        function onCurrentLayoutNameChanged() {
            if (HyprlandXkb.layoutCodes.length <= 1) return;
            root.protectionMessage = "";
            root.currentIndicator = "layout";
            root.triggerOsd();
        }
    }

    Connections {
        target: PowerProfiles
        function onProfileChanged() {
            root.protectionMessage = "";
            root.currentIndicator = "powerProfile";
            root.triggerOsd();
        }
    }

    Connections {
        target: GlobalStates
        function onCapsLockChanged() {
            root.protectionMessage = "";
            root.currentIndicator = "capsLock";
            root.triggerOsd();
        }
    }

    Loader {
        id: osdLoader
        active: GlobalStates.osdVolumeOpen

        sourceComponent: PanelWindow {
            id: osdRoot
            color: "transparent"

            screen: root.focusedScreen ?? Quickshell.screens[0]
            readonly property bool light: root.currentIndicator === 'brightness'
            readonly property bool lower: !!dock && !dock.horizontal && root.currentIndicator === 'volume'

            WlrLayershell.namespace: "quickshell:onScreenDisplay"
            WlrLayershell.layer: WlrLayer.Overlay
            readonly property var dock: Config.options.bar.vertical ? HudTokens.placement(screen) : null
            anchors {
                top: !light && (lower || (dock ? dock.dy > 0 : !Config.options.bar.bottom))
                bottom: light || (!lower && (dock ? dock.dy < 0 : Config.options.bar.bottom))
                left: !light && !!dock && dock.dx > 0
                right: !light && !!dock && dock.dx < 0
            }
            mask: Region {}

            exclusionMode: dock ? ExclusionMode.Normal : ExclusionMode.Ignore
            exclusiveZone: 0
            margins {
                top: lower ? Math.max(0, Math.round((dock.height - osdRoot.implicitHeight) / 2) + 16) : dock ? dock.gap : Appearance.sizes.barHeight
                bottom: light ? 48 + (!dock && Config.options.bar.bottom ? Appearance.sizes.barHeight : 0) : dock ? dock.gap : Appearance.sizes.barHeight
                left: dock ? dock.gap : 0
                right: dock ? dock.gap : 0
            }

            implicitWidth: columnLayout.implicitWidth
            implicitHeight: columnLayout.implicitHeight
            visible: osdLoader.active

            ColumnLayout {
                id: columnLayout
                anchors.horizontalCenter: parent.horizontalCenter

                Item {
                    id: osdValuesWrapper
                    // Extra space for shadow
                    implicitHeight: contentColumnLayout.implicitHeight
                    implicitWidth: contentColumnLayout.implicitWidth
                    clip: true

                    Column {
                        id: contentColumnLayout
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        spacing: 0

                        Loader {
                            id: osdIndicatorLoader
                            source: root.indicators.find(i => i.id === root.currentIndicator)?.sourceUrl
                        }

                        Item {
                            id: protectionMessageWrapper
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitHeight: protectionMessageBackground.implicitHeight
                            implicitWidth: protectionMessageBackground.implicitWidth
                            visible: root.protectionMessage !== ""
                            opacity: root.protectionMessage !== "" ? 1 : 0

                            StyledRectangularShadow {
                                target: protectionMessageBackground
                            }
                            Rectangle {
                                id: protectionMessageBackground
                                anchors.centerIn: parent
                                color: Appearance.m3colors.m3error
                                property real padding: 10
                                implicitHeight: protectionMessageRowLayout.implicitHeight + padding * 2
                                implicitWidth: protectionMessageRowLayout.implicitWidth + padding * 2
                                radius: Appearance.rounding.normal

                                RowLayout {
                                    id: protectionMessageRowLayout
                                    anchors.centerIn: parent
                                    MaterialSymbol {
                                        id: protectionMessageIcon
                                        text: "dangerous"
                                        iconSize: Appearance.font.pixelSize.hugeass
                                        color: Appearance.m3colors.m3onError
                                    }
                                    StyledText {
                                        id: protectionMessageTextWidget
                                        horizontalAlignment: Text.AlignHCenter
                                        color: Appearance.m3colors.m3onError
                                        wrapMode: Text.Wrap
                                        text: root.protectionMessage
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "osdVolume"
        function caps(): void { root.currentIndicator = 'capsLock'; root.triggerOsd() }

        function brightness(): void {
            root.currentIndicator = 'brightness'
            root.triggerOsd()
        }
        function trigger() {
            root.currentIndicator = 'volume'
            root.triggerOsd();
        }

        function hide() {
            GlobalStates.osdVolumeOpen = false;
        }

        function toggle() {
            GlobalStates.osdVolumeOpen = !GlobalStates.osdVolumeOpen;
        }
    }
    GlobalShortcut {
        name: "osdVolumeTrigger"
        description: "Triggers volume OSD on press"

        onPressed: {
            root.triggerOsd();
        }
    }
    GlobalShortcut {
        name: "osdVolumeHide"
        description: "Hides volume OSD on press"

        onPressed: {
            GlobalStates.osdVolumeOpen = false;
        }
    }
}
