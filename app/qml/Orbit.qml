import QtQuick 2.12
import "Orbit.js" as Flight

Item {
    id: board
    objectName: "orbit"
    width: 344
    height: 414
    property bool ru: false
    property int stage: 0
    property int planetIndex: 2
    property bool paused: false
    property bool enhanced: false
    signal solved(int stars)
    signal failed()
    signal effect(string name)

    readonly property var path: Flight.course(stage)
    property bool started: false
    property bool done: false
    property real elapsed: 0
    property int cursor: 0
    property int lane: 0
    readonly property int maxLives: 3
    property int lives: maxLives
    property int collected: 0
    property bool charged: false
    readonly property bool shield: started ? charged : enhanced
    property bool absorbed: false
    readonly property bool discharging: absorbed && elapsed - burstAt < 720
    property real switched: -1000
    property real origin: inner
    readonly property real inner: 105
    readonly property real outer: 151
    readonly property real angle: heading(elapsed)
    readonly property real distance: radiusAt(elapsed)
    property real burstAt: -1000
    property real burstX: 0
    property real burstY: 0
    property bool crash: false
    readonly property bool damaged: crash && elapsed - burstAt < 720
    readonly property real burst: Math.min(1, (elapsed - burstAt) / 400)

    function heading(t) { return Math.PI + t * 2 * Math.PI / path.lap }
    function radiusAt(t) {
        var p = Math.max(0, Math.min(1, (t - switched) / 175))
        return origin + ((lane ? outer : inner) - origin) * p * p * (3 - 2 * p)
    }
    function changeOrbit() {
        if (paused || done) return
        origin = distance
        switched = elapsed
        lane = 1 - lane
        effect("start")
        if (!started) {
            charged = enhanced
            started = true
            clock.start()
        }
    }
    function advance() {
        // Evaluate each crossing exactly once, including on slow frames.
        while (cursor < path.events.length && elapsed >= path.events[cursor].at) {
            var note = path.events[cursor++]
            // A tap changes the target immediately, but the ship is still
            // moving. Sample the nearer track at the exact crossing time.
            var r = radiusAt(note.at)
            var track = r > (inner + outer) / 2 ? 1 : 0
            var result = Flight.cross(note, track, lives, collected, shield)
            var hit = result.lives < lives
            charged = result.shield
            lives = result.lives
            collected = result.collected
            absorbed = result.absorbed
            crash = hit
            if (hit || result.absorbed || note.crystal) {
                burstX = 172 + Math.cos(note.angle) * r
                burstY = 172 + Math.sin(note.angle) * r
                burstAt = elapsed
                effect(result.absorbed ? "wrap" : hit ? "miss" : "buy")
            }
            if (!lives) {
                done = true
                clock.stop()
                failed()
                return
            }
        }
        if (elapsed >= path.duration) {
            done = true
            solved(lives)
        }
    }
    onStageChanged: {
        if (!started) return
        clock.stop()
        started = false
        done = false
        cursor = lane = collected = elapsed = 0
        lives = maxLives
        charged = crash = absorbed = false
        switched = burstAt = -1000
        origin = inner
    }
    NumberAnimation {
        id: clock
        target: board
        property: "elapsed"
        from: 0
        to: board.path.duration
        duration: board.path.duration
        paused: board.paused && running
    }
    onElapsedChanged: if (started && !done) advance()

    // Fixed geometry, rendered once. Only the ship, its wake and the next
    // set of markers move. No per-frame painting of the planet or tracks.
    Rectangle {
        x: 91; y: 91; width: 162; height: width; radius: width/2
        color: "#182b4b"
        border.color: "#293d60"
    }
    Planet { x: 96; y: 96; width: 152; height: width; index: board.planetIndex }
    Repeater {
        model: 2
        Rectangle {
            readonly property real r: index ? board.outer : board.inner
            x: 172-r; y: 172-r; width: 2*r; height: width; radius: r
            antialiasing: true
            color: "transparent"
            border.width: 1
            border.color: board.lane === index ? "#659fba" : "#3e5478"
        }
    }
    Repeater {
        model: 36
        Rectangle {
            readonly property real theta: Math.PI * index / 18
            readonly property real d: index % 3 === 0 ? 5 : 2
            x: 172 + (board.outer + 9) * Math.cos(theta) - d / 2
            y: 172 + (board.outer + 9) * Math.sin(theta) - 0.75
            width: d; height: 1.5
            rotation: index * 10
            color: "#486183"
        }
    }
    Component {
        id: jewel
        Canvas {
            width: 72; height: 72; scale: 1/3
            onPaint: {
                var ctx = getContext("2d")
                ctx.beginPath()
                ctx.moveTo(36, 1); ctx.lineTo(63, 36)
                ctx.lineTo(36, 71); ctx.lineTo(9, 36); ctx.closePath()
                ctx.fillStyle = "#ffb336"; ctx.fill()
                ctx.beginPath()
                ctx.moveTo(36, 3); ctx.lineTo(62, 36); ctx.lineTo(10, 36)
                ctx.fillStyle = "#ffd36b"; ctx.fill()
                ctx.beginPath()
                ctx.moveTo(36, 3); ctx.lineTo(36, 36); ctx.lineTo(10, 36)
                ctx.fillStyle = "#fff4cc"; ctx.fill()
                ctx.beginPath()
                ctx.moveTo(36, 69); ctx.lineTo(36, 36); ctx.lineTo(10, 36)
                ctx.fillStyle = "#ffca48"; ctx.fill()
            }
        }
    }
    Component {
        id: rock
        Canvas {
            width: 72; height: 72; scale: 1/3
            onPaint: {
                var ctx = getContext("2d")
                ctx.beginPath()
                ctx.moveTo(7, 21); ctx.lineTo(27, 5); ctx.lineTo(52, 8)
                ctx.lineTo(67, 25); ctx.lineTo(62, 50); ctx.lineTo(47, 66)
                ctx.lineTo(17, 61); ctx.lineTo(4, 45); ctx.closePath()
                ctx.fillStyle = "#bf425e"; ctx.fill()
                ctx.strokeStyle = "#ff8392"; ctx.lineWidth = 5; ctx.stroke()
                ctx.beginPath(); ctx.arc(28, 28, 11, 0, 2*Math.PI)
                ctx.fillStyle = "#822c4c"; ctx.fill()
                ctx.beginPath(); ctx.arc(45, 48, 7, 0, 2*Math.PI); ctx.fill()
                ctx.beginPath(); ctx.arc(51, 23, 5, 0, 2*Math.PI)
                ctx.fillStyle = "#ff92a2"; ctx.fill()
            }
        }
    }
    Repeater {
        model: board.path.events
        Item {
            id: gate
            readonly property var note: modelData
            readonly property real until: note.at - board.elapsed
            readonly property real ahead: Math.abs(board.path.lap) - 480 - until
            readonly property real radius: note.lane ? board.outer : board.inner
            readonly property real dx: Math.cos(note.angle)
            readonly property real dy: Math.sin(note.angle)
            visible: index >= board.cursor && ahead >= 0
            opacity: visible ? Math.min(1, ahead/240) : 0
            Item {
                x: 172 + gate.dx * gate.radius
                y: 172 + gate.dy * gate.radius
                visible: gate.note.crystal
                scale: visible ? 1 + .09 * Math.cos(gate.until / 131) : 1
                Rectangle {
                    anchors.centerIn: parent
                    width: 32; height: 32; radius: 16
                    color: "#27ffd36b"
                }
                Loader {
                    anchors.centerIn: parent
                    active: gate.visible && gate.note.crystal
                    sourceComponent: jewel
                }
            }
            Item {
                x: 172 + gate.dx * (board.inner + board.outer - gate.radius)
                y: 172 + gate.dy * (board.inner + board.outer - gate.radius)
                Rectangle {
                    anchors.centerIn: parent
                    width: 30; height: 30; radius: 15
                    color: "#29ff7387"
                }
                Loader {
                    anchors.centerIn: parent
                    active: gate.visible
                    rotation: active ? gate.until / 23 : 0
                    sourceComponent: rock
                }
            }
        }
    }
    Repeater {
        model: 12
        Rectangle {
            readonly property real time: board.elapsed - 18 * (12 - index)
            readonly property real theta: board.heading(time)
            readonly property real r: board.radiusAt(time)
            width: 2 + index * .63; height: width; radius: width/2
            x: 172 + Math.cos(theta) * r - radius
            y: 172 + Math.sin(theta) * r - radius
            opacity: .09 + index * .062
            color: "#54ebcb"
        }
    }
    Item {
        x: 172 + Math.cos(board.angle) * board.distance
        y: 172 + Math.sin(board.angle) * board.distance
        rotation: board.angle * 180/Math.PI + (board.path.lap > 0 ? 180 : 0)
        Rectangle {
            visible: board.shield
            anchors.centerIn: parent
            width: 40; height: width; radius: width/2
            border.width: 2
            border.color: "#8ee4ff"
            color: "#553996ff"
            scale: 1 + .035 * Math.sin(board.elapsed / 170)
            antialiasing: true
        }
        Rectangle {
            anchors.centerIn: parent
            width: 35; height: width; radius: width/2
            color: board.crash && board.burst < 1 ? "#aaff7387" : "#3454ebcb"
        }
        Canvas {
            anchors.centerIn: parent
            width: 96; height: 96; scale: 1/3
            onPaint: {
                var ctx = getContext("2d")
                ctx.beginPath()
                ctx.moveTo(48, 5); ctx.lineTo(84, 83); ctx.lineTo(48, 70)
                ctx.lineTo(12, 83); ctx.closePath()
                ctx.fillStyle = "#f5f8ff"; ctx.fill()
                ctx.strokeStyle = "#0b1730"; ctx.lineWidth = 5; ctx.lineJoin = "round"; ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(48, 34); ctx.lineTo(65, 69)
                ctx.lineTo(48, 63); ctx.lineTo(31, 69); ctx.closePath()
                ctx.fillStyle = "#1fc6ae"; ctx.fill()
            }
        }
    }
    Item {
        x: board.burstX; y: board.burstY
        visible: board.burst < 1
        opacity: 1 - board.burst
        Rectangle {
            visible: board.discharging
            anchors.centerIn: parent
            width: 40 + 49 * board.burst; height: width; radius: width/2
            color: "transparent"
            border.width: 2
            border.color: "#8ee4ff"
            antialiasing: true
        }
        Repeater {
            model: 9
            Rectangle {
                readonly property real theta: index * 2 * Math.PI / 9
                readonly property real d: 10 + (1 - Math.pow(1-board.burst, 2)) * (index%2 ? 17 : 26)
                width: 6; height: 4; radius: 1
                color: board.discharging ? "#8ee4ff" : board.crash ? "#ff7387" : "#ffd36b"
                x: d * Math.cos(theta) - 3
                y: d * Math.sin(theta) - 2
                rotation: index * 40 + board.burst * 80
            }
        }
    }

    Item {
        x: 10; y: 344; width: 324; height: 26
        Loader { x: 11 - width/2; y: 13 - height/2; sourceComponent: jewel; scale: .86 }
        Label {
            x: 27; anchors.verticalCenter: parent.verticalCenter
            text: board.collected + " / " + board.path.total
            font.pixelSize: 15; font.bold: true; color: "#ffd36b"
        }
        Rectangle {
            x: 83; y: 10; width: 73; height: 6; radius: 3
            color: "#344869"
            Rectangle {
                height: 6; radius: 3
                width: parent.width * board.elapsed / board.path.duration
                color: "#54ebcb"
            }
        }
        Label {
            x: 159; width: 40
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            color: "#afc5e1"; font.pixelSize: 13; font.bold: true
            text: Math.ceil((board.path.duration - board.elapsed) / 1000) + (board.ru ? " с" : " s")
        }
        Emblem {
            objectName: "orbitShield"
            x: 201; width: 20
            anchors.verticalCenter: parent.verticalCenter
            symbol: "shield"; tone: "#8ee4ff"
            visible: board.shield
        }
        Label {
            objectName: "orbitLives"
            x: 222; width: 36
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: board.lives + "/" + board.maxLives
            color: board.damaged ? "#ff8b9b" : "#f5f8ff"
            font.pixelSize: 15; font.bold: true
            Accessible.name: (board.ru ? "Жизни " : "Lives ") + text
        }
        // A system emoji font can ignore Text.color. Remove the actual heart
        // when a life is lost, keeping each slot in the same position.
        Row {
            x: 261
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Repeater {
                model: board.maxLives
                Item {
                    width: 19; height: width
                    Emblem {
                        width: parent.width
                        symbol: "heart"; tone: "#ff7387"
                        visible: index < board.lives
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 11; height: 3; radius: 1.5
                        color: "#566b8f"
                        visible: index >= board.lives
                    }
                }
            }
        }
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 375
        color: board.damaged ? "#ff8b9b" : board.discharging ? "#8ee4ff" : board.started ? "#afc5e1" : "#54ebcb"
        font.pixelSize: 14
        font.bold: !board.started || board.discharging || board.damaged
        text: board.damaged ? (board.ru ? "Столкновение! −1 жизнь" : "Collision! −1 life") :
              board.discharging ? (board.ru ? "Щит поглотил удар" : "Shield absorbed the hit") :
              board.ru ? "Коснись экрана, чтобы сменить орбиту" : "Tap anywhere to switch orbits"
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 396
        color: "#afc5e1"
        font.pixelSize: 12
        text: board.ru ? "Собирай кристаллы, обходи астероиды" : "Collect crystals and dodge the asteroids"
    }
    MouseArea {
        anchors.fill: parent
        enabled: !board.paused && !board.done
        onPressed: board.changeOrbit()
    }
}
