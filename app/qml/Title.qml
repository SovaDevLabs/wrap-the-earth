import QtQuick 2.12

Item {
    id: title
    property string label
    property real unit
    readonly property string family: Qt.platform.os === "osx" ? "Arial" : "Ubuntu"
    // Draw the two outlines once, below the blue face of the lettering.
    Canvas {
        id: canvas
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d")
            c.clearRect(0,0,width,height)
            var u = title.unit
            c.save()
            c.font = "bold " + Math.round(32*u) + "px " + title.family
            c.lineJoin = "round"
            c.lineCap = "round"
            c.textAlign = "center"
            c.textBaseline = "alphabetic"
            var x = width/2, y = height/2 + 11*u
            c.translate(x,y)
            var k = Math.min(1.05, (width - 16*u) / Math.max(1,c.measureText(title.label).width))
            c.scale(k, 1)
            c.strokeStyle = "#23395e"
            c.lineWidth = 12*u
            c.strokeText(title.label, 0, 0)
            c.strokeStyle = "#ffffff"
            c.lineWidth = 6.8*u
            c.strokeText(title.label, 0, 0)
            var gradient = c.createLinearGradient(0,-24*u,0,0)
            gradient.addColorStop(0, "#9acbff")
            gradient.addColorStop(1, "#619bf2")
            c.fillStyle = gradient
            c.fillText(title.label, 0, 0)
            c.restore()
        }
    }
    onLabelChanged: canvas.requestPaint()
}
