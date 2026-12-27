import qs.modules.common
import qs.modules.common.functions
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

MaterialShape { // App icon
    id: root
    property var appIcon: ""
    property var summary: ""
    property var urgency: NotificationUrgency.Normal
    property bool isUrgent: urgency === NotificationUrgency.Critical
    property var image: ""
    property real materialIconScale: 0.57
    property real appIconScale: 0.8
    property real smallAppIconScale: 0.49
    property real materialIconSize: implicitSize * materialIconScale
    property real appIconSize: implicitSize * appIconScale
    property real smallAppIconSize: implicitSize * smallAppIconScale
    property string appName: ""
    property string body: ""
    // Browsers send their own logo for WhatsApp; show the contact instead.
    readonly property bool isWhatsApp: /web\.whatsapp\.com/i.test(body) || /whatsapp/i.test(appName)
    readonly property string initial: {
        if (!isWhatsApp) return ""
        const first = Array.from(String(summary ?? "").replace(/^[\s~"'().,!?*_\[\]-]+/, ""))[0] ?? ""
        return /[\d+]/.test(first) ? "" : first.toUpperCase()
    }
    readonly property string imageSource: resolve(image)
    readonly property string iconSource: {
        if (isWhatsApp) return ""
        const own = ownIconFailed ? "" : resolve(appIcon)
        if (own || !appName) return own
        const entry = DesktopEntries.heuristicLookup(appName)
        return entry?.icon ? resolve(entry.icon) : ""
    }
    property bool imageFailed: false
    property bool ownIconFailed: false
    property bool appIconFailed: false
    onImageSourceChanged: imageFailed = false
    onAppIconChanged: ownIconFailed = appIconFailed = false

    // Empty when a themed icon is missing, so the "missing texture" is never drawn.
    // Paths load as files: senders delete them, and only files report that as an error.
    function resolve(source) {
        const s = String(source ?? "")
        const name = s.startsWith("image://icon/") ? s.slice(13) : s
        if (name.startsWith("/")) return "file://" + name
        if (name === "" || /^[a-z]+:/i.test(name)) return name
        return Quickshell.iconPath(name, true)
    }

    implicitSize: 38 * scale
    property list<var> urgentShapes: [
        MaterialShape.Shape.VerySunny,
        MaterialShape.Shape.SoftBurst,
    ]
    shape: isUrgent ? urgentShapes[Math.floor(Math.random() * urgentShapes.length)] : MaterialShape.Shape.Circle

    color: isUrgent ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer
    Loader {
        id: materialSymbolLoader
        active: (root.imageSource == "" || root.imageFailed) && (root.iconSource == "" || root.appIconFailed)
        anchors.fill: parent
        sourceComponent: root.initial ? initialComponent : symbolComponent
    }
    Component {
        id: initialComponent
        StyledText {
            text: root.initial
            color: isUrgent ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer
            font.pixelSize: root.implicitSize * 0.45
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    Component {
        id: symbolComponent
        MaterialSymbol {
            text: {
                const defaultIcon = NotificationUtils.findSuitableMaterialSymbol("")
                const guessedIcon = NotificationUtils.findSuitableMaterialSymbol(root.summary)
                return (root.urgency == NotificationUrgency.Critical && guessedIcon === defaultIcon) ?
                    "priority_high" : guessedIcon
            }
            color: isUrgent ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer
            iconSize: root.materialIconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    Loader {
        id: appIconLoader
        active: (root.imageSource == "" || root.imageFailed) && root.iconSource != "" && !root.appIconFailed
        anchors.centerIn: parent
        sourceComponent: IconImage {
            id: appIconImage
            implicitSize: root.appIconSize
            asynchronous: true
            source: root.iconSource
            onStatusChanged: {
                if (status !== Image.Error) return
                if (root.ownIconFailed) root.appIconFailed = true
                else root.ownIconFailed = true
            }
        }
    }
    Loader {
        id: notifImageLoader
        active: root.imageSource != "" && !root.imageFailed
        anchors.fill: parent
        sourceComponent: Item {
            anchors.fill: parent
            StyledImage {
                id: notifImage
                anchors.fill: parent
                readonly property int size: parent.width

                source: root.imageSource
                fillMode: Image.PreserveAspectCrop
                cache: false
                antialiasing: true
                asynchronous: true
                onStatusChanged: if (status === Image.Error) root.imageFailed = true

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: notifImage.size
                        height: notifImage.size
                        radius: Appearance.rounding.full
                    }
                }
            }
            // Only show clean profile picture without secondary badge overlay
        }
    }
}
