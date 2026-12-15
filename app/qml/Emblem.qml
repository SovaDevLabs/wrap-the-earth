import QtQuick 2.12

// Hand-drawn symbols in a 40-unit square, rasterized at 3x for mobile displays.
Item {
    id: icon
    property string symbol
    property color tone: "#54ebcb"
    width: 40
    height: width
    onSymbolChanged: art.requestPaint()
    onToneChanged: art.requestPaint()
    Canvas {
        id: art
        anchors.centerIn: parent
        width: 120
        height: 120
        scale: icon.width / width
        onPaint: {
            var g = getContext("2d")
            g.clearRect(0,0,width,height)
            g.save()
            g.scale(3,3)
            g.lineCap = "round"
            g.lineJoin = "round"
            g.strokeStyle = icon.tone
            g.fillStyle = icon.tone
            g.lineWidth = 2.5
            function ball(x,y,r,fill) {
                g.beginPath()
                g.arc(x,y,r,0,Math.PI*2)
                if (fill) g.fill()
                else g.stroke()
            }
            function line(points,fill) {
                g.beginPath()
                g.moveTo(points[0],points[1])
                for (var i = 2; i < points.length; i+=2) g.lineTo(points[i],points[i+1])
                if (fill) {g.closePath();g.fill()}
                else g.stroke()
            }
            switch (icon.symbol) {
            case "heart":
                g.beginPath()
                g.moveTo(20,37)
                g.bezierCurveTo(-17,11,12,-7,20,9)
                g.bezierCurveTo(28,-7,57,11,20,37)
                g.fill()
                break
            case "shield":
                line([20,2,35,8,35,19,31,28,20,37,9,28,5,19,5,8,20,2])
                line([13,18,18,23,27,13])
                break
            case "Orbit":
                ball(20,20,7,true)
                g.save()
                g.translate(20,20);g.rotate(-0.56);g.scale(1,0.53)
                ball(0,0,17,false)
                g.restore()
                g.fillStyle = "#fff4c4";ball(30,8.5,3.8,true)
                break
            case "Gravity":
                g.save()
                g.translate(20,20);g.rotate(0.7)
                g.fillStyle = "#ffcf89"
                line([17-20,12,-2,18,0,14,2,18,3,12],true)
                g.fillStyle = icon.tone
                line([-5,2,-11,8,-11,14,-4,9,4,9,11,14,11,8,5,2],true)
                g.fillStyle = "#fff4dd"
                g.beginPath()
                g.moveTo(-4.4,10)
                g.quadraticCurveTo(-9,-7,0,-17)
                g.quadraticCurveTo(9,-7,4.4,10)
                g.closePath()
                g.fill()
                g.fillStyle = "#ba5739";ball(0,-3,3.4,true)
                g.restore()
                break
            case "Stars":
                g.lineWidth = 2.1
                line([5,24,15,9,32,14,25,32,15,9])
                ball(5,24,3.1,true);ball(25,32,3.2,true);ball(32,14,3.8,true)
                g.fillStyle="#fcf5ff"
                line([15,1,17,7,23,9,17,11,15,17,13,11,7,9,13,7],true)
                break
            case "star":
                var pts = []
                for (var j=0;j<10;j++) {
                    var r = j%2 ? 9.5 : 18.5
                    pts.push(20+Math.sin(j*Math.PI/5)*r,21-Math.cos(j*Math.PI/5)*r)
                }
                line(pts,true)
                break
            case "gear":
                g.lineWidth = 3.2
                line([5,12,35,12]);line([5,28,35,28])
                ball(14,12,5,true);ball(26,28,5,true)
                g.fillStyle="#142740";ball(14,12,2,true);ball(26,28,2,true)
                break
            case "next": case "back":
                g.lineWidth=3.5
                if(icon.symbol==="back") line([25,9,14,20,25,31])
                else line([15,9,26,20,15,31])
                break
            case "classic":
                ball(23,24,12,false);line([11,24,11,6]);ball(11,6,3,true)
                break
            case "today":
                line([17,3,32,12,32,29,17,37,4,29,4,12,17,3])
                line([18,9,10,22,17,22,15,30,26,16,19,16,21,9],true)
                break
            case "lock":
                g.beginPath()
                g.arc(20,16,8,Math.PI,2*Math.PI)
                g.stroke()
                line([8,16,32,16,32,34,8,34],true)
                g.fillStyle="#182c48";ball(20,24,3,true)
                break
            case "pause":
                g.fillRect(10,8,7,24);g.fillRect(23,8,7,24)
                break
            case "retry":
                g.beginPath()
                g.arc(20,21,13,-1.7,3.65)
                g.stroke()
                line([5,8,6,17,15,15])
                break
            }
            g.restore()
        }
    }
}
