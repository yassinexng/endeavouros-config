import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

MouseArea {
    id: root
    required property var fileModelData
    property bool isDirectory: fileModelData.fileIsDir
    property bool useThumbnail: !isDirectory && Images.isValidImageByName(fileModelData.fileName)

    property alias colBackground: background.color
    property alias colText: wallpaperItemName.color
    property alias radius: background.radius
    property alias margins: background.anchors.margins
    property alias padding: wallpaperItemColumnLayout.anchors.margins
    margins: Appearance.sizes.wallpaperSelectorItemMargins
    padding: Appearance.sizes.wallpaperSelectorItemPadding
    readonly property bool isFavorite: isWallpaper && (Config.options.wallpaperSelector.favorites ?? []).includes(fileModelData.filePath)
    readonly property bool isWallpaper: !isDirectory && useThumbnail

    signal activated()

    function toggleFavorite() {
        const favorites = [...(Config.options.wallpaperSelector.favorites ?? [])];
        const index = favorites.indexOf(fileModelData.filePath);
        if (index >= 0) favorites.splice(index, 1);
        else favorites.push(fileModelData.filePath);
        Config.options.wallpaperSelector.favorites = favorites;
    }

    hoverEnabled: true
    onClicked: root.activated()

    Rectangle {
        id: background
        anchors.fill: parent
        radius: Appearance.rounding.normal
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        ColumnLayout {
            id: wallpaperItemColumnLayout
            anchors.fill: parent
            spacing: 4

            Item {
                id: wallpaperItemImageContainer
                Layout.fillHeight: true
                Layout.fillWidth: true

                Loader {
                    id: thumbnailShadowLoader
                    active: Effects.depthShadow && !Effects.reduceMotion && thumbnailImageLoader.item?.status === Image.Ready
                    anchors.fill: thumbnailImageLoader
                    sourceComponent: StyledRectangularShadow {
                        target: thumbnailImageLoader
                        anchors.fill: undefined
                        radius: Appearance.rounding.small
                    }
                }

                Loader {
                    id: thumbnailImageLoader
                    anchors.fill: parent
                    active: root.useThumbnail
                    sourceComponent: WallpaperPreview {
                        fileUrl: root.fileModelData.fileUrl ?? root.fileModelData.fileURL ?? ""
                        preview: Wallpapers.previews[root.fileModelData.filePath] ?? ""
                        modified: root.fileModelData.fileModified
                        fileSize: root.fileModelData.fileSize
                        revision: Wallpapers.previewRevision
                        clip: true

                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: wallpaperItemImageContainer.width
                                height: wallpaperItemImageContainer.height
                                radius: Appearance.rounding.small
                            }
                        }
                    }
                }

                Loader {
                    id: iconLoader
                    active: !root.useThumbnail
                    anchors.fill: parent
                    sourceComponent: DirectoryIcon {
                        fileModelData: root.fileModelData
                    }
                }
            }

            StyledText {
                id: wallpaperItemName
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 10

                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.smaller
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }
                text: fileModelData.fileName
            }
        }
    }

    RippleButton {
        anchors {
            top: parent.top
            right: parent.right
            margins: 6
        }
        visible: root.isWallpaper && (root.containsMouse || root.isFavorite)
        implicitWidth: 26
        implicitHeight: 26
        buttonRadius: Appearance.rounding.full
        toggled: root.isFavorite
        onClicked: root.toggleFavorite()
        contentItem: MaterialSymbol {
            anchors.centerIn: parent
            text: "favorite"
            fill: root.isFavorite ? 1 : 0
            iconSize: Appearance.font.pixelSize.normal
            color: root.isFavorite ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
        }
        StyledToolTip {
            text: root.isFavorite ? Translation.tr("Remove from favorites") : Translation.tr("Add to favorites")
        }
    }
}
