import QtQuick
import QtTest
import "../modules/ii/wallpaperSelector" as Picker

TestCase {
    id: testCase
    name: "WallpaperPreview"

    Component {
        id: preview
        Picker.WallpaperPreview {
            width: 128
            height: 96
            fileUrl: Qt.resolvedUrl("../assets/images/default_wallpaper.png")
            modified: new Date(1000)
            fileSize: 1
        }
    }

    function test_warmReuse() {
        const cold = createTemporaryObject(preview, testCase)
        tryCompare(cold, "status", Image.Ready)
        cold.destroy()
        wait(0)
        const warm = createTemporaryObject(preview, testCase)
        compare(warm.status, Image.Ready)
    }

    function test_invalidationAndBounds() {
        const item = createTemporaryObject(preview, testCase, {width: 4000, height: 3000})
        tryCompare(item, "status", Image.Ready)
        verify(item.sourceSize.width <= 512 && item.sourceSize.height <= 512)
        const original = item.source.toString()
        item.modified = new Date(2000)
        verify(item.source.toString() !== original)
        const edited = item.source.toString()
        item.revision++
        verify(item.source.toString() !== edited)
        tryCompare(item, "status", Image.Ready)
    }
}
