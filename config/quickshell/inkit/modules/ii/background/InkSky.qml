pragma ComponentBehavior: Bound
import QtQuick
import qs.services

Item {
    id: sky
    property real t: 0
    readonly property string conditions: InkFx.on('weather') ? (Weather.lastPayload?.current?.weatherDesc?.[0]?.value ?? '') : ''
    readonly property bool snow: /snow|sleet|blizzard/i.test(conditions)
    readonly property bool wet: snow || /rain|drizzle|shower/i.test(conditions)
    Repeater {
        model: sky.wet ? (InkFx.battery ? 7 : 18) : 0
        delegate: Rectangle {
            required property int index
            width: sky.snow ? 3 : 1; height: sky.snow ? 3 : 11
            radius: 1.5; color: '#e2edff'; opacity: sky.snow ? .47 : .27
            rotation: sky.snow ? 0 : 9
            readonly property real phase: (sky.t*(sky.snow ? .051 : .36)+index*.618)%1
            x: ((index*.382+1.1-phase*.08)%1)*sky.width + (sky.snow ? 9*Math.sin(index+sky.t) : 0)
            y: phase*(sky.height+24)-12
        }
    }
    Timer {
        interval: InkFx.battery ? 125 : 50
        running: sky.visible && InkFx.clearDesk && (sky.wet || InkFx.on('birds') || InkFx.on('stars'))
        repeat: true
        onTriggered: sky.t += interval / 1000
    }
    Repeater {
        model: InkFx.on('stars') ? (InkFx.battery ? 8 : 20) : 0
        delegate: Rectangle {
            required property int index
            x: sky.width * ((index*67+9)%101)/101
            y: sky.height * ((index*31+4)%43)/100
            width: index%3 ? 1 : 2; height: width; radius: 1
            color: '#fff2d8'; opacity: .38 + .24*Math.sin(sky.t*1.3 + index*7)
        }
    }
    Repeater {
        model: InkFx.on('birds') ? (InkFx.battery ? 2 : 4) : 0
        delegate: Item {
            id: bird
            required property int index
            x: ((sky.t*22+sky.width*.25+index*33)%(sky.width+210))-105
            y: sky.height*.17 + 12*Math.sin(index*2) + 6*Math.sin(sky.t*.6+index)
            opacity: .57
            readonly property real wing: 17+13*Math.sin(sky.t*5+index)
            Rectangle { x:-7; width:7; height:1.5; radius:1; color:'#231e1b'; transformOrigin:Item.Right; rotation:bird.wing }
            Rectangle { width:7; height:1.5; radius:1; color:'#231e1b'; transformOrigin:Item.Left; rotation:-bird.wing }
        }
    }
}
