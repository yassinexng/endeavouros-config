import QtQuick
import qs.services

Canvas {
    id: sphere
    required property color tint
    property real phase: 0
    readonly property bool spinning: visible && InkFx.on('globe')
    Timer {
        running: sphere.spinning
        interval: InkFx.battery ? 125 : 50
        repeat: true
        onTriggered: {
            sphere.phase = (sphere.phase + interval * .00045) % (2*Math.PI)
            sphere.requestPaint()
        }
    }
    onPaint: {
        if (!spinning) return
        const c = getContext('2d'), radius = Math.min(width,height)*.445
        const pitch = .37, cp = Math.cos(pitch), sp = Math.sin(pitch)
        const roll = -.32, cr = Math.cos(roll), sr = Math.sin(roll)
        c.clearRect(0,0,width,height)
        c.strokeStyle = tint; c.fillStyle = tint
        // Rotate a unit sphere about its tilted polar axis, then project it.
        function project(lat,lon) {
            const h = Math.cos(lat), x = h*Math.sin(lon+phase), y = Math.sin(lat), z = h*Math.cos(lon+phase)
            const v = y*cp-z*sp, d = y*sp+z*cp, k = radius*4/(4-d)
            return [width/2+(x*cr-v*sr)*k,height/2+(x*sr+v*cr)*k,d]
        }
        const pi = Math.PI
        for (let side=0;side<2;side++) {
            c.beginPath(); c.globalAlpha = side ? .80 : .19; c.lineWidth = side ? .95 : .65
            for (let i=0;i<17;i++) {
                const meridian = i<12
                let pen=false
                for (let j=0;j<=28;j++) {
                    const p = project(meridian ? pi*(j/28-.5) : pi*(i-14)/6, meridian ? pi*i/6 : pi*j/14)
                    if ((p[2]>.25) !== !!side) { pen=false; continue }
                    if (pen) c.lineTo(p[0],p[1]); else c.moveTo(p[0],p[1])
                    pen=true
                }
            }
            c.stroke()
        }
        c.globalAlpha=.9; c.beginPath(); c.arc(width/2,height/2,radius*4/Math.sqrt(15),0,2*pi); c.stroke()
        for (const point of [[.42,0],[-.45,2.1],[.14,4.2]]) {
            const p=project(point[0],point[1]); if (p[2]<.25) continue
            c.beginPath(); c.arc(p[0],p[1],1.6,0,2*pi); c.fill()
        }
    }
}
