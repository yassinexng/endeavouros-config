import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.verticalBar.popups as Panels

Flickable {
    id: studio
    clip: true
    contentWidth: width
    contentHeight: contents.implicitHeight + 64
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    readonly property var items: Object.values(Config.modules)
    readonly property var network: Config.modules['button.network']
    readonly property bool shown: Config.moduleEnabled('bar')
    property var edit
    property var undo
    property bool failed: false
    property var previousPlacement: null
    function applyPlacement(edge, rail) {
        Config.setNestedValue('bar.vertical', rail)
        Config.setNestedValue('bar.inkEdge', edge)
        Config.sync()
    }
    enabled: !writer.running && !Config.recovering

    function change(key, patch) {
        const after = items.slice()
        const index = after.findIndex(item => item.id === key)
        if (!patch) after.splice(index, 1)
        else if (index < 0) after.push(Object.assign({id: key}, patch))
        else after[index] = Object.assign({}, after[index], patch)
        save(after)
    }

    function save(after) {
        edit = {before: items, after}
        writer.stdinEnabled = true
        writer.running = true
    }

    Process {
        id: writer
        command: ['python3', '-B', Directories.scriptPath + '/ink_settings.py', 'studio']
        onRunningChanged: if (running) {
            write(JSON.stringify(studio.edit) + '\n')
            stdinEnabled = false
        }
        onExited: code => {
            studio.failed = code !== 0
            studio.undo = studio.failed ? null : studio.edit
            Config.sync()
        }
    }

    Shortcut {
        sequence: 'Ctrl+R'
        enabled: studio.enabled && !studio.shown
        onActivated: studio.change('bar', {enabled: true})
    }
    ColumnLayout {
        id: contents
        width: Math.min(1080, Math.max(320, studio.width - 64))
        x: (studio.width-width)/2; y: 32
        spacing: 16
        StyledText { text: 'Desktop preferences'; font.pixelSize: 26; font.weight: Font.DemiBold; color: HudTokens.colTextHigh }
        StudioSection {
            heading: 'Scenes'; glyph: 'desktop_windows'
            Flow {
                Layout.fillWidth: true; spacing: 8
                Repeater {
                    model: ['Auto','Standard','Development','Gaming','Music','Focus','Presentation','Battery']
                    Panels.Chip {
                        required property string modelData
                        text: modelData; selected: Config.options.scene.mode === modelData
                        onClicked: Config.setNestedValue('scene.mode', modelData)
                    }
                }
            }
            StyledText {
                Layout.fillWidth: true; wrapMode: Text.Wrap; color: HudTokens.colMuted
                text: ({Auto:'Follow calls, power and playback.', Standard:'Use your regular desktop.', Development:'Keep workspace tools visible.', Gaming:'Pause telemetry and quiet notifications.', Music:'Keep media controls within reach.', Focus:'Silence routine interruptions.', Presentation:'Hide notification contents and telemetry.', Battery:'Reduce motion and background sampling.'})[Config.options.scene.mode] || ''
            }
        }
        StudioSection {
            heading: 'Sidebar & Mission Control'; glyph: 'view_quilt'
            StudioSwitch { objectName: 'mission-toggle'; label: 'Mission Control on Super'; keyPath: 'bar.missionControl'; stateValue: Config.options.bar.missionControl }
            RowLayout {
                Layout.fillWidth: true
                StyledText { text: 'Position'; color: HudTokens.colText; Layout.fillWidth: true }
                Panels.Chip {
                    visible: studio.previousPlacement !== null
                    text: 'Undo position'
                    objectName: 'undo-edge'
                    onClicked: {
                        const previous = studio.previousPlacement
                        studio.previousPlacement = null
                        studio.applyPlacement(previous.edge, previous.rail)
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Repeater {
                    model: ['left','top','right','bottom']
                    Panels.Chip {
                        required property string modelData
                        objectName: 'ink-edge-' + modelData
                        Layout.fillWidth: true
                        text: modelData[0].toUpperCase() + modelData.slice(1)
                        selected: Config.options.bar.vertical && Config.options.bar.inkEdge === modelData
                        onClicked: {
                            if (selected) return
                            studio.previousPlacement = {edge: Config.options.bar.inkEdge, rail: Config.options.bar.vertical}
                            studio.applyPlacement(modelData, true)
                        }
                    }
                }
            }
            StyledText {
                Layout.fillWidth: true; wrapMode: Text.Wrap; color: HudTokens.colMuted
                text: !studio.shown ? 'Rail hidden. Restore it under Rail controls below.'
                    : !Config.options.bar.vertical ? 'Choose an edge to switch to the Inkit rail.'
                    : (Config.options.bar.missionControl ? 'Tap Super to open Mission Control from the ' + Config.options.bar.inkEdge + ' edge.' : 'Mission Control is off. Workspace shortcuts still work.')
                      + (Object.values(Config.monitors).some(m => m.inkEdge) ? ' Display overrides take priority.' : '')
            }
        }
        GridLayout {
            Layout.fillWidth: true; columns: contents.width > 840 ? 2 : 1
            rowSpacing: 16; columnSpacing: 16
        StudioSection {
            heading: 'Rail controls'; glyph: 'view_sidebar'
            property bool across: ['top','bottom'].includes(Config.options.bar.inkEdge)
            id: controls
            Repeater {
                model: [ ['workspaces','Workspaces'], ['privacy','Devices'], ['clock','Clock'], ['media','Music'], ['session','Power'], ['volume','Volume'], ['wifi','Wi-Fi'], ['bluetooth','Bluetooth'], ['battery','Battery'] ]
                RowLayout {
                    id: row
                    required property var modelData
                    readonly property string key: modelData[0]
                    Layout.fillWidth: true
                    spacing: 4
                    StyledText {
                        Layout.fillWidth: true; Layout.minimumWidth: 0
                        text: row.modelData[1]; elide: Text.ElideRight; color: HudTokens.colText
                    }
                    Repeater {
                        model: ['start','center','end','hidden']
                        Panels.Chip {
                            required property string modelData
                            required property int index
                            objectName: 'rail-' + row.key + '-' + modelData
                            text: (controls.across ? ['Left','Center','Right','Off'] : ['Top','Center','Bottom','Off'])[index]
                            Accessible.name: row.modelData[1] + ': ' + text
                            selected: Config.options.bar.controls[row.key] === modelData
                            onClicked: Config.setNestedValue('bar.controls.' + row.key, modelData)
                        }
                    }
                }
            }
    RowLayout {
        Panels.Chip {
            text: studio.shown ? 'Hide rail' : 'Restore rail (Ctrl+R)'
            onClicked: studio.change('bar', {enabled: !studio.shown})
        }
        Panels.Chip {
            text: 'Undo'
            enabled: !!studio.undo && JSON.stringify(studio.items) === JSON.stringify(studio.undo.after)
            onClicked: studio.save(studio.undo.before)
        }
    }
    StyledText { visible: studio.failed; text: 'Rail not saved. Check settings and retry.' }
    Panels.Chip {
        text: studio.network?.enabled ? 'Remove extra Network' : 'Add extra Network'
        onClicked: studio.change('button.network', studio.network?.enabled ? null : {
            type: 'button', version: 1, enabled: true, action: 'wifi', icon: 'wifi', label: 'Network'
        })
    }
    Flow {
        Layout.fillWidth: true; spacing: 8
        visible: studio.network?.enabled ?? false
        Panels.Chip {
            text: 'Right click: ' + (studio.network?.secondary === 'bluetooth' ? 'Bluetooth' : 'Sidebar')
            onClicked: studio.change('button.network', {secondary: studio.network?.secondary === 'bluetooth' ? 'sidebar' : 'bluetooth'})
        }
        Panels.Chip {
            text: studio.network?.group === 'end' ? 'Move to center' : 'Move to end'
            onClicked: studio.change('button.network', {group: studio.network?.group === 'end' ? 'center' : 'end'})
        }
        Panels.Chip { id: inspect; checkable: true; selected: checked; text: 'Inspect source' }
    }
    ColumnLayout {
        visible: inspect.checked && !!studio.network
        Layout.fillWidth: true
        Layout.fillHeight: true
        StyledText { text: 'button.network · Wi-Fi · GlobalStates.wifiPopupOpen' }
        StyledComboBox {
            id: files
            Layout.fillWidth: true
            model: ['modules/ii/verticalBar/RailControl.qml', 'modules/ii/verticalBar/InkRail.qml',
                    'modules/ii/verticalBar/RailButtons.qml', 'modules/settings/InkStudio.qml']
        }
        FileView { id: sourceFile; path: inspect.checked ? Quickshell.shellPath(files.currentText) : '' }
        ScrollView {
            Layout.fillWidth: true
            Layout.preferredHeight: 240
            TextArea { readOnly: true; color: HudTokens.colText; background: null; textFormat: TextEdit.PlainText; text: sourceFile.text() }
        }
    }
        }
        ColumnLayout {
            Layout.fillWidth: true; Layout.preferredWidth: 400; Layout.alignment: Qt.AlignTop; spacing: 16
        StudioSection {
            heading: 'Search & motion'; glyph: 'animation'
            StudioSwitch { label: 'Wallpaper clock in search'; keyPath: 'search.clockBanner'; stateValue: Config.options.search.clockBanner }
            StudioSwitch { label: 'Reduce motion'; keyPath: 'appearance.reduceMotion'; stateValue: Config.options.appearance.reduceMotion }
        }
        StudioSection {
            id: windowsSection
            heading: 'Windows'; glyph: 'select_window'
            Layout.fillHeight: false
            readonly property var prefs: Config.options.windows
            readonly property var sizes: [
                ['Border width', 'borderWidth', 0, 4], ['Rounding', 'rounding', 0, 24],
                ['Inner gaps', 'gapsIn', 0, 32], ['Outer gaps', 'gapsOut', 0, 64],
                ['Resize step', 'resizeStep', 2, 100], ['Border grab', 'borderGrab', 0, 24]
            ]
            Repeater {
                model: windowsSection.sizes
                RowLayout {
                    id: sizeRow
                    required property var modelData
                    Layout.fillWidth: true
                    StyledText { Layout.preferredWidth: 108; text: sizeRow.modelData[0] }
                    StyledSlider {
                        id: amount
                        Accessible.name: sizeRow.modelData[0]
                        from: sizeRow.modelData[2]; to: sizeRow.modelData[3]; stepSize: 1
                        usePercentTooltip: false; snapMode: Slider.SnapAlways
                        value: Config.options.windows[sizeRow.modelData[1]]
                        onMoved: Config.setNestedValue('windows.' + sizeRow.modelData[1], Math.round(value))
                    }
                    StyledText { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: Math.round(amount.value) + ' px' }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                StyledText { text: 'Animation speed'; Layout.fillWidth: true }
                StyledComboBox {
                    model: ['calm', 'normal', 'fast']
                    currentIndex: model.indexOf(windowsSection.prefs.animationSpeed)
                    onActivated: Config.setNestedValue('windows.animationSpeed', currentText)
                }
            }
            StudioSwitch { label: 'Borders follow the music'; keyPath: 'windows.followMusic'; stateValue: windowsSection.prefs.followMusic }
            Panels.Chip {
                text: 'Reset'
                onClicked: {
                    const keys = windowsSection.sizes.map(item => item[1]).concat(['followMusic', 'animationSpeed']);
                    for (const key of keys) Config.setNestedValue('windows.' + key, Config.defaults['windows.' + key]);
                }
            }
        }
        StudioSection {
            heading: 'Sound'; glyph: 'tune'
            Layout.fillHeight: false
            Layout.alignment: Qt.AlignTop
            RowLayout {
                Panels.Chip {
                    id: styleSelector
                    checkable: true
                    text: 'Style: ' + Config.options.audio.mixerStyle + (checked ? ' ▴' : ' ▾')
                }
                Panels.Chip { text: 'Preview'; onClicked: Quickshell.execDetached(['qs','-c','inkit','ipc','call','volumePopup','open']) }
            }
            RowLayout {
                visible: styleSelector.checked
                Repeater {
                    model: ['Ink', 'Line', 'Studio']
                    Panels.Chip {
                        required property string modelData
                        text: modelData; selected: Config.options.audio.mixerStyle === modelData
                        onClicked: { Config.setNestedValue('audio.mixerStyle', modelData); styleSelector.checked = false }
                    }
                }
            }
            StudioSwitch { label: 'Battery sounds'; keyPath: 'sounds.battery'; stateValue: Config.options.sounds.battery }
            StudioSwitch { label: 'Pomodoro sounds'; keyPath: 'sounds.pomodoro'; stateValue: Config.options.sounds.pomodoro }
            StudioSwitch { label: 'Notification sounds'; keyPath: 'notifications.sound.enable'; stateValue: Config.options.notifications.sound.enable }
        }
        }
        }
    }
}
