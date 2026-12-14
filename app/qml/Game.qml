import QtQuick 2.12
import Qt.labs.settings 1.0
import QtMultimedia 5.12
import "Rules.js" as Rules
import "Planets.js" as Planets

Item {
    id: game
    objectName: "game"
    focus: true
    readonly property real u: Math.min(width/360, height/605)
    readonly property real boardWidth: Math.min(width, 420*u)
    readonly property real r: Rules.radius(360*u,height,level) * Planets.list[planet][7]
    property int planet: 2
    property int level: 0
    readonly property int highest: Math.min(4,cleared(planet))
    readonly property int slot: planet * 5 + level
    property string phase: "ready"
    property string panel: ""
    property real turns: 0
    property real wound: 0
    property var score: Rules.result(0, 0)
    property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
    property bool ru: prefs.language === "ru"
    property bool giftAvailable: prefs.gift !== today
    readonly property bool finished: phase === "result"
    readonly property bool busy: phase === "wrapping" || phase === "pulling"
    readonly property bool won: finished && score.won
    readonly property color ink: "#202d46"
    readonly property color red: "#e13e54"
    readonly property color green: "#13825e"
    readonly property real best: Number(prefs.records.split(",")[slot] || 0)
    Settings {
        id: prefs
        category: "game"
        property string language: Qt.locale().name.indexOf("ru") === 0 ? "ru" : "en"
        property bool audio: true
        property int coins: 0
        property int planetIndex: 2
        property string progress: "00000000"
        property int current: 0
        property int owned: 1
        property int skin: 0
        property string records: "0,0,0,0,0"
        property string gift: ""

    }
    SoundEffect { id: startSfx; source: "../assets/start.wav" }
    SoundEffect { id: wrapSfx; source: "../assets/wrap.wav" }
    SoundEffect { id: missSfx; source: "../assets/miss.wav" }
    SoundEffect { id: winSfx; source: "../assets/success.wav" }
    SoundEffect { id: buySfx; source: "../assets/buy.wav" }

    function play(effect) {
        if (prefs.audio && Qt.application.state === Qt.ApplicationActive) effect.play()
    }
    function tr(en, russian) { return ru ? russian : en }
    function percentage(value) {
        return value.toFixed(2).replace(".", ru ? "," : ".") + "%"
    }
    function reset() {
        retry.stop()
        phase = "ready"
        turns = 0
        wound = 0
    }
    function cleared(p) {
        return parseInt(prefs.progress.charAt(p), 10) || 0
    }
    function visit(p) {
        if (p < 0 || p >= 8) return
        planet = p
        prefs.planetIndex = p
        selectLevel(Math.min(cleared(p), 4))
    }
    function selectLevel(index) {
        if (index < 0 || index > highest || index > 4) return
        reset()
        level = index
        prefs.current = index
        panel = ""
    }
    function settle() {
        score = Rules.result(turns, level)
        if (score.accuracy > best) {
            var a = prefs.records.split(",")
            a[slot] = score.accuracy.toFixed(2)
            prefs.records = a.join(",")
        }
        if (score.won) {
            prefs.coins += score.reward
            var progress = prefs.progress.split("")
            progress[planet] = Math.max(cleared(planet), level+1)
            prefs.progress = progress.join("")
            prefs.current = level === 4 ? 0 : level + 1
        }
        phase = "result"
        play(score.won ? winSfx : missSfx)
        if (!score.won) retry.restart()
    }
    function openPanel(name) {
        if (busy) return
        today = Qt.formatDate(new Date(), "yyyy-MM-dd")
        panel = name
    }
    function toggleSound() {
        prefs.audio = !prefs.audio
        if (!prefs.audio) {
            startSfx.stop()
            wrapSfx.stop()
            missSfx.stop()
            winSfx.stop()
            buySfx.stop()
        } else play(buySfx)
    }
    function choose(index) {
        var flag = 1 << index
        if (!(prefs.owned & flag)) {
            if (prefs.coins < Rules.prices[index]) return
            prefs.coins -= Rules.prices[index]
            prefs.owned |= flag
        }
        prefs.skin = index
        play(buySfx)
        panel = ""
    }
    Component.onCompleted: {
        planet = Math.max(0, Math.min(prefs.planetIndex, 7))
        level = Math.max(0, Math.min(prefs.current, highest))
    }
    onWidthChanged: if (phase === "pulling") reset()
    onHeightChanged: if (phase === "pulling") reset()
    Keys.onPressed: {
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
            if (panel !== "") panel = ""
            else if (!busy) openPanel("menu")
            event.accepted = true
        }
    }
    Timer {
        id: retry
        interval: 1560
        onTriggered: if (!panel) reset()
    }
    onPanelChanged: {
        if (panel) retry.stop()
        else if (finished && !score.won) retry.restart()
    }
    NumberAnimation {
        id: wrap
        target: game
        property: "wound"
        from: 0
        to: game.turns
        duration: Math.max(430, Math.round(1730 * game.turns))
        easing.type: Easing.InOutSine
        onFinished: game.settle()
    }

    MouseArea {
        id: surface
        anchors.fill: parent
        enabled: panel === "" && phase !== "wrapping" && !won
        preventStealing: true
        property real startY
        onPressed: {
            reset()
            startY = mouse.y
            phase = "pulling"
        }
        onPositionChanged: {
            if (phase !== "pulling") return
            var length = Rules.pull(startY,mouse.y,2*Math.PI*r)
            if (turns < 0.025 && length >= 0.025) play(startSfx)
            turns = length
        }
        onReleased: {
            if (phase !== "pulling") return
            turns = Rules.pull(startY, mouse.y, 2*Math.PI*r)
            if (turns < 0.035) reset()
            else {
                phase = "wrapping"
                play(wrapSfx)
                wrap.start()
            }
        }
        onCanceled: if (phase === "pulling") reset()
    }
    Globe {
        id: globe
        unit: game.u
        radius: game.r
        planet: game.planet
        x: game.width/2 - radius
        y: game.height * 0.70 - radius
        thread: Rules.colors[prefs.skin]
        turns: game.turns
        wound: game.wound
        result: game.finished
        won: game.won
        russian: game.ru
    }

    Item {
        id: header
        width: boardWidth
        anchors.horizontalCenter: parent.horizontalCenter
        y: 8*u
        height: 105*u
        Badge {
            x: 10*u
            unit: u
            width: 82*u
            height: 39*u
            label: "    " + prefs.coins
            fill: "#666872"
            enabled: !busy
            onTapped: openPanel("shop")
            Coin { width: 24*u; x: 5*u; anchors.verticalCenter: parent.verticalCenter }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10*u
            text: tr("LEVEL ", "УРОВЕНЬ ") + (level+1) + "/5"
            color: ink
            font.pixelSize: 16*u
            font.bold: true
        }
        Badge {
            unit: u
            width: 68*u
            height: 39*u
            anchors.right: parent.right
            anchors.rightMargin: 10*u
            fill: "#626a78"
            label: "•••"
            size: 19
            enabled: !busy
            Accessible.name: tr("Options", "Настройки")
            onTapped: openPanel("menu")
        }
        Title {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 44*u
            height: 49*u
            width: 303*u
            unit: u
            label: Planets.title(game.planet, game.ru)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 99*u
            font.pixelSize: 12*u
            font.bold: true
            color: "#58657a"
            text: tr("Target 100%","Цель 100%") + " ± " + Rules.limits[level] + "%" +
                  (best > 0 ? tr("     Best ", "     Рекорд ") + percentage(best) : "")
        }
    }
    Badge {
        visible: phase === "ready"
        anchors.horizontalCenter: parent.horizontalCenter
        y: 130*u
        unit: u
        width: 144*u
        label: tr("Planets", "Планеты")
        onTapped: openPanel("atlas")
    }
    Item {
        id: dock
        y: game.height*0.295
        x: (game.width-boardWidth)/2 + u*4
        width: 54*u
        height: 124*u
        enabled: !busy
        Rectangle { anchors.fill: parent; radius: width*0.36; color: "#394155" }
        Repeater {
            model: 2
            delegate: Item {
                width: dock.width
                height: dock.height/2
                y: index*height
                scale: hit.pressed ? 0.91 : 1
                Image {
                    width: 31*u
                    height: width
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 8*u
                    source: index ? "../assets/gift.svg" : "../assets/thread.svg"
                    sourceSize.width: 144
                    sourceSize.height: 144
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 41*u
                    text: index ? tr("Gift", "Подарок") : tr("Strings","Нити")
                    font.pixelSize: 10*u
                    font.bold: true
                    color: "white"
                }
                Rectangle {
                    visible: index === 1 && giftAvailable
                    x: parent.width - 11*u
                    y: 2*u
                    width: 10*u
                    height: width
                    radius: width/2
                    color: "#ff3b5f"
                    border.width: u
                    border.color: "#394155"
                }
                MouseArea {
                    id: hit
                    anchors.fill: parent
                    onClicked: openPanel(index ? "gift" : "shop")
                }
            }
        }
    }
    Column {
        visible: phase === "ready" || (phase === "pulling" && turns === 0)
        anchors.horizontalCenter: parent.horizontalCenter
        y: game.height - 71*u
        spacing: 4*u
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 17*u
            font.bold: true
            text: tr("DRAG UP to pull the string", "Потяните нить ВВЕРХ")
            color: ink
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 14*u
            text: tr("LET GO to wrap it all the way around", "Отпустите, чтобы обернуть планету")
            color: ink
        }
    }
    Column {
        id: feedback
        visible: finished
        anchors.horizontalCenter: parent.horizontalCenter
        y: game.height * 0.34
        spacing: 2*u
        scale: finished ? 1 : 0.15
        Behavior on scale { NumberAnimation { duration: 230; easing.type: Easing.OutBack } }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 21*u
            font.bold: true
            text: tr("COMPLETION", "ДЛИНА НИТИ")
            color: ink
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 36*u
            font.bold: true
            text: percentage(score.percent)
            color: won ? green : red
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            font.bold: true
            font.pixelSize: 19*u
            text: won ? (level === 4 ? tr("ALL CLEAR!", "ВСЕ 5 ПРОЙДЕНЫ!") :
                        (score.reward === 20 ? tr("PERFECT!", "ТОЧНО В ЦЕЛЬ!") : tr("GREAT!", "ОТЛИЧНО!"))) :
                  score.close ? tr("SO CLOSE", "ПОЧТИ!") :
                  score.short ? tr("TOO SHORT", "КОРОТКОВАТО") : tr("TOO LONG", "ДЛИННОВАТО")
            color: ink
        }
    }
    Row {
        visible: won
        anchors.horizontalCenter: parent.horizontalCenter
        y: height + feedback.y + feedback.height - 18*u
        spacing: 5*u
        Coin { width: 21*u }
        Text { text: "+" + score.reward; font.bold: true; color: ink; font.pixelSize: 18*u }
    }
    Badge {
        visible: won
        anchors.horizontalCenter: parent.horizontalCenter
        y: game.height - 78*u
        unit: u
        width: 224*u
        height: 56*u
        fill: green
        label: level === 4 ? tr("Choose a planet","Выбрать планету") : tr("Next level","Следующий уровень")
        onTapped: level === 4 ? openPanel("atlas") : selectLevel(level+1)
    }
    Loader {
        anchors.fill: parent
        active: panel !== ""
        sourceComponent: panel === "atlas" ? atlasComponent : panelsComponent
    }
    Component { id: atlasComponent; Atlas {} }
    Component { id: panelsComponent; Panels {}
    }
}
