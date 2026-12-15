import QtQuick 2.12

Item {
    id: world
    property int planetIndex
    property bool daily
    property bool moving
    property bool locked
    property real diameter: 134
    signal navigate(int direction)
    // The full-resolution planet and the static haze do not rotate with the probe.
    Canvas {
        id: haze
        anchors.centerIn: parent
        width: 640
        height: 640
        scale: world.diameter*2.15/width
        onPaint: {
            var c=getContext("2d")
            var glow=c.createRadialGradient(320,320,140,320,320,318)
            glow.addColorStop(0,"#5867c4ff")
            glow.addColorStop(0.35,"#213a88ff")
            glow.addColorStop(1,"#003770ca")
            c.fillStyle=glow
            c.fillRect(0,0,width,height)
        }
    }
    Item {
        anchors.centerIn: parent
        width: world.diameter
        height: width
        opacity: world.locked ? 0.62 : 1
        Loader {
            active: world.planetIndex === 5 && !world.daily
            anchors.centerIn: parent
            width: parent.width*2.6
            height: width*0.52
            sourceComponent: Component { Rings {} }
        }
        Planet {
            anchors.centerIn: parent
            index: world.planetIndex
            width: 396; height: width
            scale: parent.width / width
        }
        Canvas {
            width: 420; height: width
            anchors.centerIn: parent
            scale: parent.width/width
            onPaint: {
                var c=getContext("2d")
                var shade=c.createRadialGradient(131,105,79,141,100,313)
                shade.addColorStop(0,"#00010a2a")
                shade.addColorStop(0.62,"#61000924")
                shade.addColorStop(1,"#ea020b21")
                c.beginPath()
                c.arc(210,210,209,0,Math.PI*2)
                c.fillStyle=shade
                c.fill()
                c.strokeStyle="#7174d4ff"
                c.lineWidth=3
                c.stroke()
            }
        }
        Item {
            id: track
            width: parent.width * 1.63
            height: parent.height * 0.61
            anchors.centerIn: parent
            rotation: -22
            visible: world.planetIndex !== 5 || world.daily
            property real phase: 0.66
            NumberAnimation on phase {
                from: 0.66; to: 0.66+2*Math.PI
                running: world.moving && track.visible
                duration: 14200
                loops: Animation.Infinite
            }
            Canvas {
                anchors.centerIn: parent
                width: 700; height: 262
                scale: parent.width/width
                onPaint: {
                    var c=getContext("2d")
                    c.lineWidth=4
                    c.strokeStyle="#aba9ebff"
                    c.beginPath()
                    for (var i=0; i<=100; i++) {
                        var a=-0.996 + i*(Math.PI+1.992)/100
                        var x=350+343*Math.cos(a), y=131+123.14*Math.sin(a)
                        if (i===0) c.moveTo(x,y)
                        else c.lineTo(x,y)
                    }
                    c.stroke()
                }
            }
            Rectangle {
                x: (parent.width-width)/2 + Math.cos(track.phase)*parent.width*0.49
                y: (parent.height-height)/2 + Math.sin(track.phase)*parent.height*0.47
                visible: Math.sin(track.phase) > 0 || Math.abs(Math.cos(track.phase))>0.59
                width: 17; height: width; radius: width/2
                color: "#56ffda61"
                Rectangle {
                    anchors.centerIn: parent
                    width: 9; height: width; radius: width/2
                    color: "#ffcf57"; border.color: "#fff3c9"; border.width: 1.5
                }
            }
        }
        Emblem {
            visible: world.locked
            anchors.centerIn: parent
            width: 36
            symbol: "lock"
            tone: "white"
        }
    }
    MouseArea {
        anchors.fill: parent
        property real start
        onPressed: start=mouse.x
        onReleased: {
            if (Math.abs(mouse.x-start)>38) world.navigate(mouse.x < start ? 1 : -1)
        }
    }
}
