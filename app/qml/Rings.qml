import QtQuick 2.12

Canvas {
    antialiasing: true
    onWidthChanged: requestPaint()
    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0,0,width,height)
        ctx.save()
        ctx.translate(width/2,height/2)
        ctx.rotate(-14*Math.PI/180)
        ctx.scale(width/5.2,width/5.2*0.188)
        var bands = [[1.66,1.81,"#b09a80"],[1.81,2.1,"#d4c6ad"],[2.1,2.14,"#daceb5"],
                     [2.17,2.37,"#a79885"],[2.37,2.45,"#d4cab9"],[2.47,2.49,"#96846f"]]
        for (var i = 0; i < bands.length; i++) {
            var b = bands[i]
            ctx.lineWidth = b[1]-b[0]
            ctx.strokeStyle = b[2]
            ctx.beginPath()
            ctx.arc(0,0,(b[0]+b[1])/2,0,Math.PI*2)
            ctx.stroke()
        }
        ctx.restore()
    }
}
