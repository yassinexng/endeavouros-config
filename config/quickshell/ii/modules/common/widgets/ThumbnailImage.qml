import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Thumbnail image. It currently generates to the right place at the right size, but does not handle metadata/maintenance on modification.
 * See Freedesktop's spec: https://specifications.freedesktop.org/thumbnail-spec/thumbnail-spec-latest.html
 */
StyledImage {
    id: root

    property bool generateThumbnail: true
    required property string sourcePath
    property string thumbnailSizeName: Images.thumbnailSizeNameForDimensions(sourceSize.width > 0 ? sourceSize.width : (width > 0 ? width : 256), sourceSize.height > 0 ? sourceSize.height : (height > 0 ? height : 256))
    property string thumbnailPath: {
        if (sourcePath.length == 0) return;
        const resolvedUrlWithoutFileProtocol = FileUtils.trimFileProtocol(`${Qt.resolvedUrl(sourcePath)}`);
        const encodedUrlWithoutFileProtocol = resolvedUrlWithoutFileProtocol.split("/").map(part => encodeURIComponent(part)).join("/");
        const md5Hash = Qt.md5(`file://${encodedUrlWithoutFileProtocol}`);
        return `${Directories.genericCache}/thumbnails/${thumbnailSizeName}/${md5Hash}.png`;
    }
    // Only bind to the thumbnail once it actually exists. Pointing Image at a
    // missing file emits "Cannot open" warnings while async generation catches up.
    property bool thumbnailReady: false
    source: thumbnailReady ? thumbnailPath : ""

    asynchronous: true
    smooth: true
    mipmap: false

    opacity: status === Image.Ready ? 1 : 0
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    function checkThumbnail() {
        Qt.callLater(root.startCheck)
    }
    function startCheck() {
        if (!root.thumbnailPath || root.thumbnailReady) return;
        thumbnailCheck.running = false;
        thumbnailCheck.running = true;
    }

    onThumbnailPathChanged: {
        root.thumbnailReady = false;
        root.checkThumbnail();
    }
    onSourceSizeChanged: root.checkThumbnail()
    Component.onCompleted: root.checkThumbnail()

    Process {
        id: thumbnailCheck
        command: {
            const target = FileUtils.trimFileProtocol(root.thumbnailPath);
            if (root.generateThumbnail) {
                const maxSize = Images.thumbnailSizes[root.thumbnailSizeName];
                // exit 1 = generated now, exit 2 = already present, exit 4 = failed
                return ["bash", "-c",
                    'if [ -f "$1" ]; then exit 2; fi; mkdir -p "${1%/*}" && magick -limit thread 1 -define "jpeg:size=$3" "$2" -thumbnail "$3" "$1" && exit 1 || exit 4',
                    "thumbnail", target, root.sourcePath, `${maxSize}x${maxSize}`
                ];
            }
            return ["test", "-f", target];
        }
        onExited: (exitCode, exitStatus) => {
            root.thumbnailReady = root.generateThumbnail ? (exitCode === 1 || exitCode === 2) : exitCode === 0;
        }
    }
}
