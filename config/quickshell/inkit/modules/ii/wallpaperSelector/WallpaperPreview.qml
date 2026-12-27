import QtQuick

Image {
    id: root
    required property url fileUrl
    required property date modified
    required property double fileSize
    property int revision: 0
    property string preview: ""
    readonly property real outputScale: Screen.devicePixelRatio

    // Qt keys its pixmap cache by URL and requested size. Local file I/O ignores the query.
    source: width > 0 && height > 0 && fileUrl.toString().length
        ? preview ? `file://${preview}` : `${fileUrl}?preview=${modified.getTime()}-${fileSize}-${outputScale}-${revision}` : ""
    sourceSize.width: Math.min(512, Math.ceil(width * outputScale))
    sourceSize.height: Math.min(512, Math.ceil(height * outputScale))
    asynchronous: true
    cache: true
    fillMode: Image.PreserveAspectCrop
}
