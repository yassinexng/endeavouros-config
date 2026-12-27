pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

RailPanel {
    id: root
    visible: GlobalStates.volumePopupOpen
    atEnd: true
    naturalWidth: 410
    naturalHeight: body.implicitHeight + 32
    color: "transparent"
    WlrLayershell.namespace: "quickshell:volumePopup"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property string styleName: Config.options.audio.mixerStyle
    property bool stylesOpen: false
    property bool boost: false
    property bool apps: false
    property string speakerMode: ""
    property bool refreshPending: false
    function speakerAction(action) {
        if (action === "status") speakerMode = ""
        if (!visible) return
        if (speaker.running) { refreshPending = true; return }
        speaker.command = ["sh", "-c", "hook=\"${XDG_CONFIG_HOME:-$HOME/.config}/ink/speaker-mode.sh\"; if [ -f \"$hook\" ]; then exec sh \"$hook\" \"$1\"; fi", "ink", action]
        speaker.running = true
    }
    Process {
        id: speaker
        stdout: SplitParser {
            onRead: line => {
                const state = line.trim()
                if (!root.refreshPending && ["processed", "bypass"].includes(state)) root.speakerMode = state
            }
        }
        onExited: code => {
            if (code !== 0) root.speakerMode = ""
            if (root.refreshPending) {
                root.refreshPending = false
                Qt.callLater(root.speakerAction, "status")
            }
        }
    }
    property int picker: 0
    readonly property real ceiling: Math.max(0, Math.min(boost ? 1.5 : 1,
        Config.options.audio.protection.enable ? Config.options.audio.protection.maxAllowed / 100 : Audio.hardMaxValue))
    function hide() { GlobalStates.volumePopupOpen = false }
    onVisibleChanged: {
        if (visible) {
            GlobalFocusGrab.addDismissable(root)
            speakerAction("status")
        }
        else {
            GlobalFocusGrab.removeDismissable(root)
            picker = 0; apps = false; boost = false; stylesOpen = false
        }
    }
    Connections {
        target: GlobalFocusGrab
        function onDismissed() { root.hide() }
    }
    Connections {
        target: Audio
        function onSinkChanged() { root.boost = false; root.speakerAction("status") }
    }
    IpcHandler {
        target: "volumePopup"
        function toggle(): void { GlobalStates.volumePopupOpen = !GlobalStates.volumePopupOpen }
        function open(): void { GlobalStates.volumePopupOpen = true }
        function close(): void { root.hide() }
    }

    Component {
        id: channelDelegate
        ColumnLayout {
        id: channel
        required property var modelData
        readonly property int kind: modelData === "output" ? 1 : modelData === "input" ? 2 : 0
        readonly property var node: kind === 1 ? Audio.sink : kind === 2 ? Audio.source : modelData
        readonly property string title: kind === 1 ? Translation.tr("Output") : kind === 2 ? Translation.tr("Input") : (node?.description || node?.name || "—")
        PwObjectTracker { objects: channel.kind === 0 ? [channel.node] : [] }
        readonly property var audio: node?.audio ?? null
        readonly property real level: audio?.volume ?? 0
        readonly property real limit: kind === 1 ? root.ceiling : 1
        readonly property color tint: audio?.muted || level > 1 ? HudTokens.roleDestructive : kind === 2 ? HudTokens.roleFocus : HudTokens.accent
        readonly property var devices: kind === 1 ? Audio.outputDevices : Audio.inputDevices
        Layout.fillWidth: true
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            Caption {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: channel.title
                font.weight: Font.DemiBold
            }
            Caption {
                font.family: Typo.mono.fontFamily
                color: channel.tint
                // PipeWire's cubic UI scale: unity is 0 dB, silence has no finite gain.
                text: !channel.audio ? "—" : Math.round(channel.level * 100) + "%  ·  " +
                    (channel.level > 0 ? (channel.level > 1 ? "+" : "") + (60 * Math.log10(channel.level)).toFixed(2) + " dB" : "−∞ dB")
            }
            Chip {
                enabled: !!channel.audio
                selected: !!channel.audio?.muted
                tint: HudTokens.colPink
                text: selected ? Translation.tr("Unmute") : Translation.tr("Mute")
                Accessible.name: channel.title + " " + text
                onClicked: if (channel.audio) channel.audio.muted = !channel.audio.muted
            }
        }
        PopupRow {
            visible: channel.kind !== 0
            enabled: channel.devices.length > 0
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: channel.kind === 1 ? "headphones" : "mic"
            title: channel.node ? Audio.friendlyDeviceName(channel.node) : Translation.tr("No device")
            Accessible.name: title
            active: visible && root.picker === channel.kind
            trailingContent: MaterialSymbol {
                text: root.picker === channel.kind ? "expand_less" : "expand_more"
                color: HudTokens.colNeutral; iconSize: 18
            }
            onClicked: root.picker = root.picker === channel.kind ? 0 : channel.kind
        }
        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(128, count * 40)
            visible: channel.kind !== 0 && root.picker === channel.kind
            model: visible ? channel.devices : []
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            delegate: PopupRow {
                required property var modelData
                width: ListView.view.width
                title: Audio.friendlyDeviceName(modelData)
                Accessible.name: title
                active: modelData?.id === channel.node?.id
                iconName: active ? "check" : channel.kind === 1 ? "speaker" : "mic"
                onClicked: {
                    if (!modelData) return
                    if (channel.kind === 1) Audio.setDefaultSink(modelData)
                    else Audio.setDefaultSource(modelData)
                    root.picker = 0
                }
            }
        }
        Slider {
            id: slider
            Layout.fillWidth: true
            implicitHeight: 28
            leftPadding: 8; rightPadding: 8
            enabled: !!channel.audio && channel.limit > 0
            Accessible.name: channel.title
            to: Math.max(0.01, channel.limit)
            value: Math.min(channel.level, to)
            stepSize: 0.01
            snapMode: Slider.SnapAlways
            wheelEnabled: true
            onMoved: {
                if (channel.audio) channel.audio.volume = Math.min(channel.limit, value)
                Qt.callLater(slider.resync)
            }
            function resync() { value = Qt.binding(() => Math.min(channel.level, slider.to)) }
            background: Rectangle {
                x: slider.leftPadding; width: slider.availableWidth
                height: root.styleName === "Line" ? 3 : root.styleName === "Studio" ? 14 : 8
                y: (slider.height - height) / 2; radius: height / 2
                    color: HudTokens.roleFloating
                Rectangle {
                    width: parent.width * slider.visualPosition; height: parent.height; radius: parent.radius
                    color: channel.tint; opacity: channel.audio?.muted ? 0.4 : 1
                }
                Repeater {
                    model: root.styleName === "Studio" ? 23 : 0
                    Rectangle {
                        required property int index
                        x: Math.round(parent.width * (index + 1) / 24)
                        width: 2; height: parent.height; color: HudTokens.surfaceStep1
                    }
                }
                Rectangle {
                    visible: slider.to > 1
                    x: parent.width / slider.to; width: 2; height: parent.height + 8; y: -4
                    color: HudTokens.colWhite
                }
            }
            handle: Rectangle {
                implicitWidth: root.styleName === "Studio" ? 6 : 14
                implicitHeight: root.styleName === "Studio" ? 22 : 14
                radius: width / 2
                x: slider.leftPadding + slider.visualPosition * slider.availableWidth - width / 2
                y: (slider.height - height) / 2
                color: slider.pressed ? channel.tint : HudTokens.colWhite
                border.color: slider.visualFocus ? channel.tint : HudTokens.roleBackground
                scale: slider.hovered || slider.visualFocus ? 1.15 : 1
                Behavior on scale { NumberAnimation { duration: Effects.duration(90) } }
            }
        }
    }

    }
    Rectangle {
        anchors.fill: parent
        radius: HudTokens.radiusLarge
        color: HudTokens.roleSurface
        border.color: HudTokens.edge
        focus: root.visible
        Keys.onEscapePressed: {
            if (root.picker) root.picker = 0
            else root.hide()
        }
        Flickable {
            anchors.fill: parent; anchors.margins: 16
            contentHeight: body.implicitHeight; contentWidth: width
            clip: true; boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            ColumnLayout {
                id: body
                width: parent.width
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    StyledText {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: Translation.tr("Volume & Sound")
                        font.family: Typo.header.fontFamily
                        font.pixelSize: Typo.header.pixelSize
                        font.weight: Typo.header.weight
                        color: HudTokens.colTextHigh
                        elide: Text.ElideRight
                    }
                    Chip {
                        text: root.styleName
                        Accessible.name: 'Change slider style'
                        onClicked: root.stylesOpen = !root.stylesOpen
                        contentItem: RowLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            StyledText {
                                text: root.styleName
                                font.pixelSize: Typo.label.pixelSize
                                color: HudTokens.colText
                            }
                            MaterialSymbol {
                                text: root.stylesOpen ? "expand_less" : "expand_more"
                                iconSize: 14
                                color: HudTokens.colNeutral
                            }
                        }
                    }
                    Chip {
                        text: Translation.tr("Mixer")
                        onClicked: {
                            Quickshell.execDetached(["sh", "-c", Config.options.apps.volumeMixer])
                            root.hide()
                        }
                    }
                    RippleButton {
                        id: volumeCloseButton
                        implicitWidth: 28
                        implicitHeight: 28
                        buttonRadius: HudTokens.radiusLarge
                        colBackground: "transparent"
                        colBackgroundHover: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha18)
                        colRipple: ColorUtils.applyAlpha(HudTokens.colPink, HudTokens.alpha25)
                        Accessible.name: Translation.tr("Close")
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "close"
                            iconSize: 16
                            color: volumeCloseButton.hovered ? HudTokens.colPink : HudTokens.colMuted
                        }
                        onClicked: root.hide()
                    }
                }
                RowLayout {
                    visible: root.stylesOpen
                    Repeater {
                        model: ["Ink", "Line", "Studio"]
                        Chip {
                            required property string modelData
                            Layout.fillWidth: true
                            text: modelData
                            selected: root.styleName === modelData
                            onClicked: {
                                Config.setNestedValue('audio.mixerStyle', modelData)
                                root.stylesOpen = false
                            }
                        }
                    }
                }
                Repeater { model: ["output"]; delegate: channelDelegate }
                RowLayout {
                    visible: root.speakerMode !== ""
                    enabled: !speaker.running
                    Caption { text: Translation.tr("Speaker processing"); Layout.fillWidth: true }
                    Chip {
                        text: Translation.tr("Clarity")
                        selected: root.speakerMode === "processed"
                        onClicked: if (!selected) root.speakerAction("processed")
                    }
                    Chip {
                        text: Translation.tr("Bypass")
                        selected: root.speakerMode === "bypass"
                        onClicked: if (!selected) root.speakerAction("bypass")
                    }
                }
                RowLayout {
                    Chip {
                        enabled: !!Audio.sink?.audio && (!Config.options.audio.protection.enable || Config.options.audio.protection.maxAllowed > 100)
                        text: Translation.tr("Allow >100%")
                        selected: root.boost; tint: HudTokens.colPink
                        onClicked: root.boost = !root.boost
                    }
                    Caption {
                        Layout.fillWidth: true
                        visible: root.boost || Audio.value > 1
                        text: Translation.tr("Extra gain can clip")
                        color: HudTokens.colPink
                    }
                    Chip {
                        visible: Audio.value > 1
                        text: "100%"
                        onClicked: if (Audio.sink?.audio) Audio.sink.audio.volume = Math.min(root.ceiling, 1)
                    }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: HudTokens.edge }
                Repeater { model: ["input"]; delegate: channelDelegate }
                Chip {
                    Layout.fillWidth: true
                    selected: root.apps
                    text: Translation.tr("Applications") + "  ·  " + Audio.outputAppNodes.length
                    onClicked: { root.apps = !root.apps; root.picker = 0 }
                }
                Repeater {
                    model: root.visible && root.apps ? Audio.outputAppNodes : []
                    delegate: channelDelegate
                }
            }
        }
    }
}
