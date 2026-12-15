import QtQuick 2.12
import "Stars.js" as Sky

Item {
    id: puzzle
    width: 344
    height: 414
    property bool ru: false
    property int stage: 0
    property int planetIndex: 2
    property bool paused: false
    property bool enhanced: false
    signal solved(int stars)
    signal effect(string name)

    readonly property var chart: Sky.chart(stage)
    property var route: []
    readonly property int head: route.length ? route[route.length-1] : -1
    readonly property int count: Math.max(0, route.length-1)
    readonly property int total: chart.edges.length
    readonly property bool complete: count === total
    readonly property bool locked: paused || complete
    readonly property var scanner: enhanced ? Sky.scan(chart, route) : null
    readonly property bool danger: enhanced && scanner && scanner.edges.length > 0
    readonly property bool trapped: {
        if (!route.length || complete) return false
        for (var i = 0; i < chart.points.length; ++i)
            if (Sky.allowed(chart, route, i)) return false
        return true
    }
    readonly property int first: Sky.hint(chart, []).next
    readonly property int focusStar: suggested >= 0 ? suggested : head < 0 ? first : head
    readonly property color gold: "#ffd36b"
    readonly property color mint: "#54ebcb"
    property int suggested: -1
    property bool mistake: false
    property bool helped: false
    property int badStar: -1
    property bool rewound: false
    property string errorText: ""
    property real pulse: 0
    property real burst: 0

    function tr(en, rus) { return ru ? rus : en }
    function reset() {
        warning.stop()
        pop.stop()
        burst = 0
        input.tracing = false
        route = []
        suggested = badStar = -1
        mistake = helped = rewound = false
        errorText = ""
        drawing.requestPaint()
    }
    onStageChanged: reset()
    onRouteChanged: drawing.requestPaint()
    onBadStarChanged: drawing.requestPaint()
    onSuggestedChanged: drawing.requestPaint()
    onEnhancedChanged: drawing.requestPaint()
    onPausedChanged: {
        if (paused) input.tracing = false
    }

    function fail(i, message) {
        mistake = true
        badStar = i
        errorText = message
        warning.restart()
        effect("miss")
    }
    function step(i) {
        if (locked || i === head) return
        if (!route.length && !Sky.canFinish(chart, [i])) {
            fail(i, tr("Start on the gold star", "Начни с золотой звезды"))
            return
        }
        if (!Sky.allowed(chart, route, i)) {
            fail(i, Sky.edgeId(chart, head, i) < 0 ?
                tr("Follow a line to the next star", "Выбери звезду на соседней линии") :
                tr("Already traced! Try a blue line", "Эта линия пройдена. Выбери синюю"))
            return
        }
        suggested = badStar = -1
        rewound = false
        route = route.concat([i])
        pop.restart()
        if (complete) {
            effect("wrap")
            solved(Sky.reward(mistake, helped))
        } else if (trapped) {
            mistake = true
            effect("miss")
        } else {
            effect("start")
        }
    }
    function undo() {
        if (locked || !route.length) return
        if (count > 0) mistake = true
        rewound = false
        suggested = badStar = -1
        route = route.slice(0,-1)
        effect("start")
    }
    function hint() {
        if (locked || suggested >= 0) return
        helped = true
        var h = Sky.hint(chart, route)
        rewound = h.path.length < route.length
        route = h.path
        badStar = -1
        suggested = h.next
        effect("buy")
    }

    PauseAnimation {
        id: warning
        duration: 1150
        paused: puzzle.paused && running
        onFinished: puzzle.badStar = -1
    }
    NumberAnimation on pulse {
        from: 0
        to: 1
        duration: 1500
        loops: Animation.Infinite
        running: !puzzle.complete
        paused: puzzle.paused && running
    }
    NumberAnimation {
        id: pop
        target: puzzle
        property: "burst"
        from: 1
        to: 0
        duration: 360
        easing.type: Easing.OutQuad
        paused: puzzle.paused && running
    }

    // Only the small cursor and the pulse animate. Repaint the map on a move.
    Canvas {
        id: drawing
        width: 344
        height: 344
        antialiasing: true
        onPaint: {
            var c = getContext("2d")
            var pts = chart.points, links = chart.edges
            var taken = Sky.drawn(chart, route)
            c.clearRect(0,0,width,height)
            c.lineCap = "round"
            function dot(x, y, r, color) {
                c.beginPath()
                c.arc(x,y,r,0,Math.PI*2)
                c.fillStyle = color
                c.fill()
            }
            function link(a, b, weight, tint) {
                c.beginPath()
                c.moveTo(a[0],a[1])
                c.lineTo(b[0],b[1])
                c.strokeStyle = tint
                c.lineWidth = weight
                c.stroke()
            }
            for (var pass = 0; pass < 2; ++pass) {
                for (var k = 0; k < links.length; ++k) {
                    var used = taken.indexOf(k) >= 0
                    if (used !== (pass === 1)) continue
                    var e = links[k], a = pts[e[0]], b = pts[e[1]]
                    var hintLine = suggested >= 0 && head >= 0 &&
                        ((e[0] === head && e[1] === suggested) ||
                         (e[1] === head && e[0] === suggested))
                    if (used || hintLine) {
                        link(a,b,8,hintLine ? "rgba(255,211,107,.14)" : "rgba(84,235,203,.13)")
                        link(a,b,3,hintLine ? gold : mint)
                    } else if (danger && scanner.edges.indexOf(k) >= 0) {
                        link(a,b,2,"#ff7387")
                    } else {
                        link(a,b,2,"#57759f")
                    }
                }
            }
            // Mark hazards near the current star, clear of line crossings.
            if (danger) {
                var src = pts[head]
                for (var m = 0; m < scanner.edges.length; ++m) {
                    var edge = links[scanner.edges[m]]
                    var dst = pts[edge[0] === head ? edge[1] : edge[0]]
                    var dx = dst[0]-src[0], dy = dst[1]-src[1]
                    var t = Math.min(.5, 37 / Math.sqrt(dx*dx+dy*dy))
                    var cx = src[0] + dx*t, cy = src[1] + dy*t
                    dot(cx,cy,9,"#0b1730")
                    link([cx-4,cy-4],[cx+4,cy+4],2.5,"#ff7387")
                    link([cx-4,cy+4],[cx+4,cy-4],2.5,"#ff7387")
                }
            }
            for (var i = 0; i < pts.length; ++i) {
                var x = pts[i][0], y = pts[i][1]
                var target = i === suggested || (head < 0 && i === first)
                var accent = i === badStar || (i === head && trapped) ? "#ff7387" :
                       target ? gold : route.indexOf(i) >= 0 ? mint : "#f5f8ff"
                var current = i === head
                var available = head >= 0 && Sky.allowed(chart, route, i)
                var radius = target || current ? 14 : 11
                c.globalAlpha = target || current ? .18 : .08
                dot(x,y,radius+6,accent)
                c.globalAlpha = 1
                dot(x,y,radius+1, current || target || available ? accent : "#5c779c")
                dot(x,y,radius-0.8,"#0e203f")
                c.beginPath()
                for (var j = 0; j < 8; ++j) {
                    var r = (j%2 ? .29 : .78)*radius
                    var angle = j * Math.PI/4
                    var px = x + r*Math.cos(angle), py = y + r*Math.sin(angle)
                    if (j === 0) c.moveTo(px,py)
                    else c.lineTo(px,py)
                }
                c.closePath()
                c.fillStyle = accent
                c.fill()
            }
        }
    }
    Rectangle {
        visible: input.tracing && head >= 0 && !locked
        x: head < 0 ? 0 : chart.points[head][0]
        y: head < 0 ? 0 : chart.points[head][1]-1
        height: 2
        width: Math.sqrt(Math.pow(input.lastX-x,2)+Math.pow(input.lastY-y,2))
        transformOrigin: Item.Left
        rotation: Math.atan2(input.lastY-y,input.lastX-x)*180/Math.PI
        color: mint
        opacity: .46
    }
    Rectangle {
        x: focusStar >= 0 && focusStar < chart.points.length ? chart.points[focusStar][0]-radius : 0
        y: focusStar >= 0 && focusStar < chart.points.length ? chart.points[focusStar][1]-radius : 0
        height: width
        width: 32 + 22*pulse
        radius: width/2
        opacity: complete ? 0 : .8*(1-pulse)
        color: "transparent"
        border.width: 1.5
        border.color: trapped ? "#ff7387" : head < 0 || suggested >= 0 ? gold : mint
    }
    Rectangle {
        visible: head >= 0 && burst > 0
        x: visible && head < chart.points.length ? chart.points[head][0]-radius : 0
        y: visible && head < chart.points.length ? chart.points[head][1]-radius : 0
        height: width
        width: 60 - 36*burst
        radius: width/2
        opacity: burst*.42
        color: mint
    }
    MouseArea {
        id: input
        width: 344
        height: 344
        preventStealing: true
        enabled: !puzzle.locked
        property bool tracing: false
        property real lastX: 0
        property real lastY: 0
        onPressed: {
            lastX = mouse.x
            lastY = mouse.y
            var hit = Sky.hits(chart,lastX,lastY,lastX,lastY,24)
            if (hit.length) puzzle.step(hit[0].i)
            tracing = !puzzle.locked && (!hit.length ? head < 0 : hit[0].i === head)
        }
        function trace(x,y) {
            if (!tracing || puzzle.locked) return
            var hit = Sky.hits(chart,lastX,lastY,x,y,18)
            for (var i = 0; i < hit.length && !puzzle.locked; ++i) {
                var idx = hit[i].i
                if (head < 0 || Sky.allowed(chart, route, idx)) puzzle.step(idx)
                // An invalid starting star rejects this gesture once, even
                // when many move events arrive while still touching it.
                if (head < 0) {
                    tracing = false
                    return
                }
            }
            lastX = Math.max(0, Math.min(344,x))
            lastY = Math.max(0, Math.min(344,y))
        }
        onPositionChanged: trace(mouse.x,mouse.y)
        onReleased: {
            trace(mouse.x,mouse.y)
            // Passing near an unrelated star is fine. Deliberately ending
            // on it must follow the same rules as tapping it.
            if (tracing && !puzzle.locked && head >= 0) {
                var end = Sky.hits(chart, mouse.x, mouse.y, mouse.x, mouse.y, 18)
                if (end.length && end[0].i !== head) puzzle.step(end[0].i)
            }
            tracing = false
        }
        onCanceled: tracing = false
    }

    Label {
        x: 2
        y: 344
        width: 340
        height: 24
        font.pixelSize: 14
        minimumPixelSize: 11
        fontSizeMode: Text.Fit
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: complete ? mint : trapped || badStar >= 0 ? "#ff7387" :
               suggested >= 0 || head < 0 ? gold : danger ? "#ff7387" : "#afc5e1"
        text: complete ? tr("Constellation complete!", "Созвездие собрано!") :
              trapped ? tr("Dead end. Undo a move or use a hint", "Тупик. Отмени ход или возьми подсказку") :
              badStar >= 0 ? errorText :
              rewound ? tr("Path repaired. Follow the gold line", "Путь исправлен. Иди по золотой линии") :
              suggested >= 0 ? tr("Tap the gold star", "Коснись золотой звезды") :
              head < 0 ? tr("Start on gold. Trace each line once", "От золотой звезды пройди все линии по разу") :
              danger && scanner.stranded ? tr("No way through. Undo a move", "Все пути ведут в тупик. Отмени ход") :
              danger ? tr("A red cross marks a dead end", "Крестик отмечает путь в тупик") :
              tr("Drag or tap stars. Use each line once", "Веди по линиям или нажимай на звёзды")
    }
    Label {
        x: 117
        y: 372
        width: 110
        height: 25
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: "#f5f8ff"
        font.pixelSize: 16
        font.bold: true
        text: count + " / " + total
    }
    Rectangle {
        x: 132
        y: 402
        width: 80
        height: 4
        radius: 2
        color: "#31476a"
        Rectangle {
            width: parent.width * count/total
            height: 4
            radius: 2
            color: mint
        }
    }
    Repeater {
        model: 2
        Rectangle {
            readonly property bool back: index === 0
            x: back ? 2 : 230
            y: 371
            width: 112
            height: 42
            radius: 14
            enabled: !locked && (back ? route.length > 0 : suggested < 0)
            opacity: enabled ? 1 : .48
            color: key.pressed ? "#314b71" : "#1a3155"
            Label {
                anchors.centerIn: parent
                text: back ? puzzle.tr("Undo", "Шаг назад") : puzzle.tr("Hint", "Подсказка")
                font.pixelSize: 14
                font.bold: true
                color: back ? "#f5f8ff" : gold
            }
            MouseArea {
                id: key
                anchors.fill: parent
                onClicked: back ? puzzle.undo() : puzzle.hint()
            }
        }
    }
}
