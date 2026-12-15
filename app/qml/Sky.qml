import QtQuick 2.12

// Static sky. Draw only when the viewport changes, never on a game tick.
Rectangle {
    color: "#0b1730"
    gradient: Gradient {
        GradientStop { position: 0; color: "#0c1932" }
        GradientStop { position: 0.53; color: "#122346" }
        GradientStop { position: 1; color: "#08142b" }
    }
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d")
            c.clearRect(0,0,width,height)
            var k = Math.min(width/360,height/630)
            for (var i = 0; i < 160; ++i) {
                var x = (0.5 + 0.5*Math.sin(i * 83.73))*width
                var y = ((i*73+17)%163)/163 * height
                var r = (0.35 + (i % 5)*0.13)*k
                c.globalAlpha = 0.12 + (i*13%9)*0.055
                c.fillStyle = i % 4 ? "#b9dfff" : "#b8a3ff"
                if (i%21 === 0) {
                    c.fillRect(x-2.4*k,y-0.44*k,4.8*k,0.88*k)
                    c.fillRect(x-0.44*k,y-2.4*k,0.88*k,4.8*k)
                } else {
                    c.beginPath()
                    c.arc(x,y,r,0,Math.PI*2)
                    c.fill()
                }
            }
            c.globalAlpha = 1
        }
    }
}
