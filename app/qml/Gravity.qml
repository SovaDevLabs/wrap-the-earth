import QtQuick 2.12
import "Gravity.js" as Flight

Item {
    id: root
    width: 344
    height: 414
    property bool ru: false
    property int stage: 0
    property int planetIndex: 2
    property bool paused: false
    property bool enhanced: false
    signal solved(int stars)
    signal effect(string name)

    property var field: Flight.level(0)
    property int attempts: 0
    property bool guided: stage === 0
    property string phase: "ready"
    property string miss: ""
    property var probe: null
    property var trail: []
    property var previous: []
    property var dots: []
    property real pullX: 0
    property real pullY: 0
    readonly property real pull: Math.sqrt(pullX * pullX + pullY * pullY)
    property real px: field.x
    property real py: field.y
    property double lastTime: 0
    property real elapsed: 0

    onStageChanged: {
        field = Flight.level(stage)
        attempts = 0
        guided = stage === 0
        previous = []
        reset("")
    }
    onPausedChanged: {
        if (phase === "aim") reset("")
        lastTime = Date.now()
    }

    function reset(reason) {
        phase = "ready"
        miss = reason
        trail = []
        probe = null
        px = field.x
        py = field.y
        pullX = pullY = 0
        if (line) line.requestPaint()
    }

    function aim(dx, dy) {
        var length = Math.sqrt(dx * dx + dy * dy)
        var factor = length > Flight.maxPull ? Flight.maxPull / length : 1
        pullX = dx * factor
        pullY = dy * factor
        // Reveal a longer forecast as help after several missed flights.
        var span = (stage === 0 ? 90 : 68) + Math.min(7, attempts) * 9 + (enhanced ? 62 : 0)
        dots = length < 10 ? [] : Flight.forecast(field, pullX, pullY, span)
        line.requestPaint()
    }

    function fire() {
        if (pull < 10) { reset(""); return }
        probe = Flight.launch(field, pullX, pullY)
        previous = []
        trail = [{x: px, y: py}]
        attempts++
        miss = ""
        guided = false
        elapsed = 0
        lastTime = Date.now()
        phase = "fly"
        effect("start")
        line.requestPaint()
    }

    function advance() {
        var now = Date.now()
        elapsed += Math.max(0, Math.min(0.08, (now - lastTime) / 1000))
        lastTime = now
        while (elapsed >= Flight.dt && !probe.result) {
            Flight.step(field, probe)
            elapsed -= Flight.dt
            if (probe.ticks % 3 === 0 || probe.result) trail.push({x: probe.x, y: probe.y})
        }
        px = probe.x
        py = probe.y
        line.requestPaint()
        if (!probe.result) return
        if (probe.result === "hit") {
            phase = "won"
            effect("buy")
            solved(Flight.stars(field, probe, attempts))
        } else {
            previous = trail
            reset(probe.result)
            effect("miss")
        }
    }

    Timer {
        interval: 16
        repeat: true
        running: root.phase === "fly" && !root.paused
        onTriggered: root.advance()
    }

    Item {
        width: 344
        height: 344
        clip: true
        // Atmosphere, gravity contours and the solid obstacles.
        Repeater {
            model: 3
            Rectangle {
                width: 2 * field.r + [10, 52, 110][index]
                height: width
                radius: width / 2
                x: field.cx - radius
                y: field.cy - radius
                color: index ? "transparent" : "#182d4e"
                border.color: "#afc5e1"
                border.width: 1
                opacity: [0.35, 0.13, 0.085][index]
            }
        }
        Planet {
            index: root.planetIndex
            x: field.cx - field.r
            y: field.cy - field.r
            width: field.r * 2
            height: width
        }
        Repeater {
            model: field.rocks
            Rectangle {
                x: modelData[0] - radius
                y: modelData[1] - radius
                width: 2 * modelData[2]
                height: width
                radius: width / 2
                color: "#664052"
                border.color: "#ff7387"
                border.width: 1.5
                Rectangle {
                    width: parent.width * 0.32; height: width; radius: width / 2
                    x: parent.width * 0.2; y: parent.height * 0.23; color: "#382c49"
                }
                Rectangle {
                    width: parent.width * 0.21; height: width; radius: width / 2
                    x: parent.width * 0.55; y: parent.height * 0.54; color: "#432c49"
                }
            }
        }
        // The small inner circle shows the precision bonus.
        Item {
            id: gate
            width: 2 * field.gate
            height: width
            x: field.gx - field.gate
            y: field.gy - field.gate
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 12; height: width; radius: width / 2
                color: "#1dffd36b"
            }
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: root.phase === "won" ? "#54ebcb" : "#342e34"
                border.width: 2.5
                border.color: "#ffd36b"
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.55; height: width; radius: width / 2
                color: "#35ffd36b"
                border.color: "#baffd36b"
            }
            Item {
                anchors.fill: parent
                RotationAnimation on rotation {
                    from: 0; to: 360; duration: 5400; loops: Animation.Infinite
                    running: true
                    paused: root.paused || root.phase === "won"
                }
                Repeater {
                    model: 4
                    Item {
                        anchors.fill: parent
                        rotation: index * 90
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: -3; width: 7; height: 7; rotation: 45; radius: 1
                            color: "#fff2bf"
                        }
                    }
                }
            }
        }

        Canvas {
            id: line
            anchors.fill: parent
            antialiasing: true

            function dot(ctx, x, y, r, color) {
                ctx.fillStyle = color
                ctx.beginPath()
                ctx.arc(x, y, r, 0, Math.PI * 2)
                ctx.fill()
            }
            function stroke(ctx, a, b, w, color) {
                ctx.strokeStyle = color
                ctx.lineWidth = w
                ctx.beginPath()
                ctx.moveTo(a.x, a.y)
                ctx.lineTo(b.x, b.y)
                ctx.stroke()
            }
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.lineCap = "round"
                var i, point
                for (i = 2; i < previous.length; i += 2)
                    dot(ctx, previous[i].x, previous[i].y, 1.3, "#607593")
                if (previous.length) {
                    point = previous[previous.length-1]
                    dot(ctx, point.x, point.y, 3, "#ff7387")
                }
                if (phase === "aim") {
                    var handle = {x: field.x + pullX, y: field.y + pullY}
                    stroke(ctx, field, handle, 2.5, "#54ebcb")
                    dot(ctx, handle.x, handle.y, 7, "#54ebcb")
                    dot(ctx, handle.x, handle.y, 4.5, "#0b1730")
                    for (i = 0; i < dots.length; i++) {
                        point = dots[i]
                        var good = point.result === "hit"
                        var bad = point.result === "planet" || point.result === "rock"
                        ctx.globalAlpha = point.result ? 1 : 1 - 0.6 * i / dots.length
                        dot(ctx, point.x, point.y, bad || good ? 4 : 2.2, bad ? "#ff7387" : good ? "#ffd36b" : "#f5f8ff")
                    }
                    ctx.globalAlpha = 1
                }
                for (i = 1; i < trail.length; i++) {
                    var hot = Math.max(0, 1 - (trail.length - i) / 20)
                    ctx.globalAlpha = 0.26 + 0.7 * hot
                    stroke(ctx, trail[i-1], trail[i], 1.4 + 3.2 * hot, "#54ebcb")
                }
                ctx.globalAlpha = 1
            }
        }

        Item {
            x: field.x; y: field.y
            readonly property var hint: Flight.hints[stage]
            readonly property real reach: stage === 0 || attempts >= 4
                                          ? Math.sqrt(hint[0] * hint[0] + hint[1] * hint[1]) : 75
            visible: root.guided && root.phase === "ready"
            rotation: Math.atan2(hint[1], hint[0]) * 180 / Math.PI
            Rectangle { x: 21; y: -1; width: parent.reach - 36; height: 2; radius: 1; color: "#54ebcb" }
            Repeater {
                model: 2
                Rectangle {
                    x: parent.reach - 27; y: -1.5; width: 12; height: 3; radius: 1.5
                    transformOrigin: Item.Right
                    rotation: index ? 40 : -40
                    color: "#54ebcb"
                }
            }
            Rectangle {
                x: parent.reach - 9; y: -9; width: 18; height: 18; radius: 9
                color: "#3054ebcb"; border.color: "#54ebcb"
            }
        }
        Item {
            x: root.px; y: root.py
            Rectangle { anchors.centerIn: parent; width: 34; height: 34; radius: 17; color: "#2254ebcb" }
            Rectangle { anchors.centerIn: parent; width: 21; height: 21; radius: 11; color: "#5554ebcb" }
            Rectangle {
                anchors.centerIn: parent
                width: 13; height: 13; radius: 7
                color: "#f5f8ff"; border.color: "#54ebcb"; border.width: 2
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: !root.paused && root.phase !== "won"
            preventStealing: true
            property real sx
            property real sy
            onPressed: {
                if (phase === "fly") {
                    previous = trail
                    reset("")
                }
                sx = mouse.x
                sy = mouse.y
                phase = "aim"
                aim(0, 0)
            }
            onPositionChanged: if (phase === "aim") aim(mouse.x - sx, mouse.y - sy)
            onReleased: {
                if (phase !== "aim") return
                aim(mouse.x - sx, mouse.y - sy)
                fire()
            }
            onCanceled: if (phase === "aim") reset("")
        }
    }

    function instruction() {
        if (phase === "won") return ru ? "Зонд в портале!" : "Through the portal!"
        if (phase === "fly") return ru ? "Коснись поля, чтобы вернуть зонд" : "Tap the field to recall the probe"
        if (phase === "aim") return ru ? "Отпусти для запуска" : "Release to launch"
        if (guided) return ru ? "Потяни зонд по стрелке и отпусти" : "Pull the probe along the arrow and let go"
        if (miss === "planet") return ru ? "Зонд упал. Целься дальше от планеты" : "Crash! Aim farther from the planet"
        if (miss === "escape") return ru ? "Зонд улетел. Тяни чуть слабее" : "Too fast! Try a shorter pull"
        if (miss === "rock") return ru ? "Облети красный астероид" : "Steer clear of the red asteroid"
        if (miss === "orbit") return ru ? "Зонд на орбите. Измени угол" : "In orbit! Try a different angle"
        return ru ? "Запусти зонд в золотое кольцо" : "Slingshot the probe into the gold ring"
    }
    Label {
        x: 4; y: 344; width: 336; height: 24
        text: root.instruction()
        font.pixelSize: 15; font.bold: true
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12
        color: "#f5f8ff"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    Label {
        x: 10; y: 372; height: 38
        verticalAlignment: Text.AlignVCenter
        color: "#afc5e1"; font.pixelSize: 13
        text: (root.ru ? "Попытка  " : "Attempt  ") + (root.attempts + (phase === "fly" || phase === "won" ? 0 : 1))
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 372; height: 38
        verticalAlignment: Text.AlignVCenter
        color: phase === "ready" ? "#ffd36b" : "#54ebcb"; font.pixelSize: 13; font.bold: true
        visible: phase !== "won"
        text: phase === "ready" ? (guided ? (ru ? "Цель — кольцо" : "Aim for gold") : "")
              : (root.ru ? "Сила  " : "Power  ") + Math.round(100 * root.pull / Flight.maxPull) + "%"
    }
    Rectangle {
        x: 237; y: 372; width: 100; height: 37; radius: 18
        visible: phase === "ready" || phase === "fly"
        color: help.pressed ? "#365270" : "#1c3556"
        Label {
            anchors.centerIn: parent
            color: "#54ebcb"; font.pixelSize: 13; font.bold: true
            text: phase === "fly" ? (ru ? "Вернуть" : "Recall") :
                  guided ? (ru ? "Скрыть" : "Hide hint") : (ru ? "Подсказка" : "Hint")
        }
        MouseArea {
            id: help; anchors.fill: parent; anchors.margins: -3
            enabled: !root.paused
            onClicked: {
                if (phase === "fly") {
                    previous = trail
                    reset("")
                } else guided = !guided
            }
        }
    }
}
