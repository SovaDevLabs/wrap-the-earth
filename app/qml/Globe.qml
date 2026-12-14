import QtQuick 2.12
import "Planets.js" as Planets

Item {
    id: globe
    property real radius
    property real turns
    property real wound
    property real unit
    property color thread
    property bool result
    property bool won
    property bool russian
    property real stroke: 2.4 * unit
    property real angle: wound * 2 * Math.PI
    property real freeLength: Math.max(0, turns - wound) * 2 * Math.PI * radius
    width: 2 * radius
    height: width
    property int planet: 2
    Loader {
        anchors.centerIn: parent
        width: 5.2 * globe.radius
        height: 2.5 * globe.radius
        active: globe.planet === 5
        sourceComponent: Component { Rings {} }
    }
    // Cache the photograph separately from the animated, transparent arc.
    Planet {
        id: photo
        anchors.fill: parent
        index: globe.planet
    }
    Canvas {
        id: disc
        anchors.fill: parent
        anchors.margins: -2.2 * globe.stroke
        antialiasing: true
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        function draw(ctx, cx, cy, r, pen, magnified) {
            var a = globe.angle
            ctx.save()
            if (magnified && lens.isImageLoaded(photo.picture))
                Planets.paint(ctx, photo.picture, globe.planet, cx, cy, r)
            ctx.lineCap = "round"
            ctx.lineWidth = pen
            if (a > 0) {
                ctx.strokeStyle = globe.won && globe.result ? "#109468" : globe.thread
                ctx.beginPath()
                ctx.arc(cx, cy, r, Math.PI, Math.PI + Math.min(a, 2*Math.PI), false)
                ctx.stroke()
            }
            if (globe.result && !globe.won) {
                ctx.strokeStyle = "#ed4251"
                ctx.lineWidth = pen * 1.25
                ctx.beginPath()
                if (globe.turns < 1)
                    ctx.arc(cx, cy, r, Math.PI + a, 3 * Math.PI, false)
                else
                    ctx.arc(cx, cy, r + pen * 1.25, Math.PI, a - Math.PI, false)
                ctx.stroke()
            }
            ctx.fillStyle = globe.thread
            ctx.beginPath()
            ctx.arc(cx-r, cy, pen * 1.32, 0, Math.PI * 2)
            ctx.fill()
            if (magnified) {
                ctx.beginPath()
                ctx.arc(cx-r*Math.cos(a), cy-r*Math.sin(a), pen, 0, Math.PI * 2)
                ctx.fill()
            }
            ctx.restore()
        }
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0,0,width,height)
            draw(ctx, width/2, height/2, globe.radius, globe.stroke, false)
        }
    }
    onWoundChanged: disc.requestPaint()
    onThreadChanged: disc.requestPaint()
    onResultChanged: {
        disc.requestPaint()
        if (result) lens.requestPaint()
    }
    onWonChanged: disc.requestPaint()
    // The free end stays on the tangent as the arc takes up the string.
    Item {
        x: globe.radius
        y: globe.radius
        rotation: globe.wound * 360
        visible: globe.freeLength > 0.1
        Rectangle {
            x: -globe.radius - width/2
            y: -height
            width: globe.stroke
            height: globe.freeLength
            color: globe.thread
            antialiasing: true
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: -height/2
                width: globe.unit * 6
                height: width
                radius: width/2
                color: globe.thread
            }
        }
    }
    Item {
        id: loupe
        visible: globe.result && !globe.won
        readonly property real mid: Math.max(-0.63, Math.min(0.63, (globe.turns - 1) * Math.PI))
        x: globe.radius * (1 - Math.cos(mid))
        y: globe.radius * (1 - Math.sin(mid))
        scale: visible ? 1 : 0.2
        Behavior on scale { NumberAnimation { duration: 230; easing.type: Easing.OutBack } }
        Rectangle {
            height: 61 * globe.unit
            width: 6 * globe.unit
            x: -width/2
            transformOrigin: Item.Top
            rotation: 45
            color: "#d93245"
            antialiasing: true
        }
        Canvas {
            id: lens
            property url previous
            onVisibleChanged: {
                if (visible && previous != photo.picture) {
                    if (previous) unloadImage(previous)
                    previous = photo.picture
                    loadImage(previous)
                }
            }
            onImageLoaded: requestPaint()
            width: 74 * globe.unit
            height: width
            x: -width/2
            y: x
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0,0,width,height)
                ctx.save()
                ctx.beginPath()
                ctx.arc(width/2,width/2,width/2-2*globe.unit,0,Math.PI*2)
                ctx.fillStyle = "#fffbf3"
                ctx.fill()
                ctx.strokeStyle = "#d93245"
                ctx.lineWidth = 3*globe.unit
                ctx.stroke()
                ctx.clip()
                var r = globe.radius * 1.48
                disc.draw(ctx, width/2 + r*Math.cos(loupe.mid), width/2 + r*Math.sin(loupe.mid),
                          r, globe.stroke * 1.48, true)
                ctx.restore()
            }
        }
        Label {
            x: -50 * globe.unit - width/2
            y: 45 * globe.unit
            color: "#cc2a40"
            font.bold: true
            font.pixelSize: 13 * globe.unit
            text: globe.turns < 1 ? (globe.russian ? "ЗАЗОР" : "GAP") :
                                    (globe.russian ? "НАХЛЁСТ" : "OVERLAP")
        }
    }
}
