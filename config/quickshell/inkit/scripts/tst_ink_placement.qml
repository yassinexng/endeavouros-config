import QtQuick
import QtTest
import "../modules/common/InkPlacement.js" as Placement
import "../modules/ii/verticalBar" as Rail

TestCase {
    name: "InkPlacement"

    Rail.RailGroup {
        id: group
        horizontal: false
        Item { width: 44; height: 38 }
        Item { width: 46; height: 46 }
    }

    function test_reflow() {
        group.forceLayout()
        compare(group.length, 84)
        group.horizontal = true
        group.forceLayout()
        compare(group.length, 90)
        compare(group.height, 46)
    }

    function test_edges() {
        const screen = {width: 1920, height: 1080, devicePixelRatio: 1}
        for (const edge of ['left', 'right', 'top', 'bottom']) {
            const d = Placement.place(screen, edge, 54, 13)
            compare(d.x, edge === 'left' ? 54 : 0)
            compare(d.y, edge === 'top' ? 54 : 0)
            compare(d.x + d.width, edge === 'right' ? 1866 : 1920)
            compare(d.y + d.height, edge === 'bottom' ? 1026 : 1080)
            compare(Math.abs(d.dx) + Math.abs(d.dy), 1)
        }
        compare(Placement.place(screen, 'bad', 54, 13).edge, 'left')
    }

    function test_overflow() {
        for (const screen of [{width:1920,height:1080,devicePixelRatio:1},
                              {width:800,height:480,devicePixelRatio:1.25},
                              {width:960,height:540,devicePixelRatio:2}]) {
            for (const edge of ['left', 'right', 'top', 'bottom']) {
                const d = Placement.place(screen, edge, 54, 13)
                for (const width of [332, 346, 348, 366, 386, 410]) {
                    const panel = Placement.panelSize(d, width, 1850)
                    verify(panel.width * d.scale <= 420 && panel.height * d.scale <= 900)
                    verify(panel.height + 2*d.gap <= d.height && panel.width + 2*d.gap <= d.width)
                    verify(panel.contentHeight > panel.height)
                }
                for (const count of [1, 5, 10]) {
                    const strip = Placement.stripLayout(d, count, 2, 225)
                    verify(strip.step > 0 && strip.width <= d.width && strip.height <= d.height)
                    verify((d.horizontal ? strip.height : strip.width) + d.gap <= 225)
                }
            }
        }
    }

    function test_paging() {
        compare(Placement.pageFor(9, 10), 0)
        compare(Placement.pageFor(10, 10), 1)
        compare(Placement.pageFor(20, 10), 2)
        compare(Placement.pageFor(16, 5), 3)
    }
}
