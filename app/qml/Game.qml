import QtQuick 2.12
import Qt.labs.settings 1.0
import QtMultimedia 5.12
import "Rules.js" as Rules
import "Arcade.js" as Arcade
import "Planets.js" as Planets

Item {
    id: game
    objectName: "game"
    focus: true
    readonly property real u: Math.min(width/360, height/605)
    readonly property real boardWidth: Math.min(width, 420*u)
    property bool profileLoaded: false
    readonly property bool exploring: !prefs.inClassic
    property bool arcade: false
    property var run: Arcade.start([0,0,0])
    property var board: run
    readonly property int tolerance: arcade ? board.tolerance : Rules.limits[level]
    readonly property bool gameOver: arcade && run.lives === 0
    readonly property var upgrades: [prefs.lives, prefs.shields, prefs.bonus]
    readonly property var rank: Arcade.rank(prefs.xp)
    property bool promoted: false
    property bool record: false
    property int earned: 0
    property int experience: 0
    readonly property real r: arcade ? Rules.radius(360*u,height,0)*board.size :
                                      Rules.radius(360*u,height,level)*Planets.list[planet][7]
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
        property string records: ""
        property string gift: ""
        property int xp: 0
        property int lives: 0
        property int shields: 0
        property int bonus: 0
        property int personalBest: 0
        property string savedRun: ""
        property bool inClassic: false
        property int port: 0
        property int gear: 0
        property int equipped: 0
        property string medals: "000000000000000000000000"
        property string dailyMedals: "000"
        property string dailyDate: ""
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
    function beginSeries() {
        reset()
        run = Arcade.start(upgrades)
        if (prefs.savedRun) {
            try {
                var saved = JSON.parse(prefs.savedRun)
                if (saved && saved.lives > 0 && saved.planet >= 0 && saved.planet < 8 &&
                    saved.size >= 0.62 && saved.size <= 1.07) run = saved
            } catch (e) { prefs.savedRun = "" }
        }
        board = run
        arcade = true
        planet = run.planet
        record = false
        panel = ""
    }
    function campaign() {
        reset()
        arcade = false
        planet = prefs.planetIndex
        level = prefs.current
        panel = ""
    }
    function purchase(i) {
        var tier = upgrades[i]
        var cost = Arcade.price(i,tier)
        if (tier >= 3 || rank.level < Arcade.requiredRank(i,tier) || cost > prefs.coins) return
        prefs.coins -= cost
        if (i === 0) prefs.lives++
        else if (i === 1) prefs.shields++
        else prefs.bonus++
        play(buySfx)
    }
    function settle() {
        var outcome = Rules.result(turns, level)
        var oldRank = rank.level
        if (arcade) {
            run = Arcade.step(board, outcome.accuracy, upgrades)
            outcome.won = run.added > 0
            earned = run.coins
            experience = run.xp
            if (run.points > prefs.personalBest) {
                record = true
                prefs.personalBest = run.points
            }
            prefs.savedRun = run.lives > 0 ? JSON.stringify(run) : ""
        } else {
            if (outcome.accuracy > best) {
                var a = prefs.records.split(",")
                a[slot] = outcome.accuracy.toFixed(2)
                prefs.records = a.join(",")
            }
            earned = 0
            experience = 0
            if (outcome.won) {
                var first = cleared(planet) <= level
                earned = outcome.reward + 2*prefs.bonus
                experience = (first ? 30 : 10) + (outcome.reward === 20 ? 10 : 0)
                var progress = prefs.progress.split("")
                progress[planet] = Math.max(cleared(planet), level+1)
                prefs.progress = progress.join("")
                prefs.current = level === 4 ? 0 : level + 1
            }
        }
        prefs.coins += earned
        prefs.xp += experience
        promoted = rank.level > oldRank
        score = outcome
        phase = "result"
        wrapSfx.stop()
        play(score.won ? winSfx : missSfx)
        if (!gameOver && (arcade || !score.won)) retry.restart()
    }
    function advance() {
        reset()
        if (arcade) {
            board = run
            planet = run.planet
        }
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
        profileLoaded = true
    }
    readonly property bool foreground: Qt.application.state === Qt.ApplicationActive
    onForegroundChanged: {
        if (!foreground) {
            if (phase === "pulling") reset()
            prefs.sync()
        }
    }
    onWidthChanged: if (phase === "pulling") reset()
    onHeightChanged: if (phase === "pulling") reset()
    Keys.onPressed: {
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
            if (exploring && expedition.item) expedition.item.back()
            else if (panel !== "") panel = ""
            else if (!busy) openPanel("menu")
            event.accepted = true
        }
    }
    Timer {
        id: retry
        interval: arcade ? (promoted ? 1450 : 930) : 1560
        onTriggered: if (!panel) advance()
    }
    onPanelChanged: {
        if (panel) retry.stop()
        else if (finished && !gameOver && (arcade || !score.won)) retry.restart()
    }
    NumberAnimation {
        id: wrap
        target: game
        property: "wound"
        from: 0
        to: game.turns
        duration: game.arcade ? Math.max(360, Math.round((910-Math.min(365,board.round*15))*game.turns)) :
                                Math.max(430, Math.round(1730 * game.turns))
        easing.type: Easing.InOutSine
        onFinished: game.settle()
    }

    Loader {
        id: expedition
        anchors.fill: parent
        active: game.profileLoaded && game.exploring
        sourceComponent: Component {
            Expedition {
                profile: prefs
                foreground: game.foreground
                onToggleAudio: game.toggleSound()
                onClassic: prefs.inClassic = true
                onSound: {
                    if (name === "buy") game.play(buySfx)
                    else if (name === "miss") game.play(missSfx)
                    else if (name === "success") game.play(winSfx)
                    else if (name === "wrap") game.play(wrapSfx)
                    else game.play(startSfx)
                }
            }
        }
    }

    Item {
        id: classic
        anchors.fill: parent
        visible: !game.exploring
        MouseArea {
            id: surface
            anchors.fill: parent
            enabled: panel === "" && phase !== "wrapping" && !gameOver && (!finished || !arcade) && !won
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
                label: ""
                Accessible.name: tr("Coins ", "Монеты ") + prefs.coins
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 32*u
                    width: parent.width - 39*u
                    text: prefs.coins
                    font.bold: true
                    font.pixelSize: 16*u
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 8*u
                    color: "white"
                }
                fill: "#666872"
                enabled: !busy
                onTapped: openPanel("shop")
                Coin { width: 24*u; x: 5*u; anchors.verticalCenter: parent.verticalCenter }
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 10*u
                text: arcade ? tr("ROUND ", "РАУНД ") + board.round : tr("LEVEL ", "УРОВЕНЬ ") + (level+1) + "/5"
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
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 99*u
                font.pixelSize: 12*u
                font.bold: true
                color: "#58657a"
                width: parent.width - 12*u
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 9*u
                text: tr("Target 100%","Цель 100%") + " ± " + tolerance + "%" +
                      (arcade ? tr("     Score ", "     Счёт ") + run.points : best > 0 ? tr("     Best ", "     Рекорд ") + percentage(best) : "")
            }
        }
        Row {
            visible: phase === "ready" && !arcade
            anchors.horizontalCenter: parent.horizontalCenter
            y: 130*u
            spacing: 7*u
            Badge {
                unit: u
                width: 106*u
                label: tr("Planets", "Планеты")
                fill: "#e5ecf6"
                ink: game.ink
                onTapped: openPanel("atlas")
            }
            Badge {
                unit: u
                width: 106*u
                label: tr("Streak", "Серия")
                fill: "#2866b5"
                onTapped: openPanel("series")
            }
        }
        Item {
            visible: phase === "ready" && !arcade
            anchors.horizontalCenter: parent.horizontalCenter
            y: 183*u
            width: 201*u
            height: 56*u
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10*u
                Label {
                    color: ink
                    text: tr("Rank ", "Ранг ") + rank.level
                    font.bold: true
                    font.pixelSize: 13*u
                }
                Label {
                    text: rank.current + " / " + rank.needed + " XP"
                    color: "#566786"
                    font.pixelSize: 13*u
                }
            }
            Rectangle {
                width: parent.width
                height: 6*u
                y: 21*u
                radius: height/2
                color: "#dce6f6"
                Rectangle {
                    height: parent.height
                    width: parent.width * rank.current / rank.needed
                    radius: height/2
                    color: "#4085e6"
                }
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 33*u
                color: "#265d9f"
                text: tr("Upgrades  ›","Улучшения  ›")
                font.pixelSize: 14*u
                font.bold: true
            }
            MouseArea { anchors.fill: parent; onClicked: openPanel("upgrades") }
        }
        Column {
            visible: arcade && !busy
            anchors.horizontalCenter: parent.horizontalCenter
            y: 128*u
            spacing: 4*u
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                color: red
                font.pixelSize: 18*u
                font.bold: true
                text: gameOver ? tr("GAME OVER", "СЕРИЯ ОКОНЧЕНА") : Array(run.lives+1).join("♥ ")
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                color: ink
                font.bold: true
                font.pixelSize: 14*u
                text: gameOver ? (record ? tr("New record!", "Новый рекорд!") :
                      tr("Best ", "Рекорд ") + prefs.personalBest) :
                      tr("Combo ","Комбо ") + run.combo + "   ×" + run.multiplier +
                      (run.shields ? tr("   Shields ","   Щиты ") + run.shields : "")
            }
            Badge {
                visible: !finished
                anchors.horizontalCenter: parent.horizontalCenter
                unit: u
                width: 180*u
                fill: "#e5ecf6"
                ink: game.ink
                label: tr("Pause streak", "Приостановить")
                onTapped: campaign()
            }
        }
        Badge {
            visible: phase === "ready" && !arcade
            anchors.horizontalCenter: parent.horizontalCenter
            y: 249*u
            unit: u
            width: 164*u
            label: tr("Expedition","Экспедиция")
            fill: "#172d4e"
            ink: "#75f3d9"
            onTapped: prefs.inClassic = false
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
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 41*u
                        text: index ? tr("Gift", "Подарок") : tr("Strings","Нити")
                        font.pixelSize: index && game.ru ? 9*u : 10*u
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
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 17*u
                font.bold: true
                text: tr("DRAG UP to pull the string", "Потяните нить ВВЕРХ")
                color: ink
            }
            Label {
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
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 21*u
                font.bold: true
                text: tr("COMPLETION", "ДЛИНА НИТИ")
                color: ink
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 36*u
                font.bold: true
                text: percentage(score.percent)
                color: won ? green : red
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                font.bold: true
                font.pixelSize: 19*u
                text: arcade && run.protectedCombo ? tr("COMBO SAVED","КОМБО СПАСЕНО") :
                      arcade && won ? ("+" + run.added + (run.healed ? "   +1 ♥" : tr(" POINTS"," ОЧК."))) :
                      won ? (level === 4 ? tr("ALL CLEAR!", "ВСЕ 5 ПРОЙДЕНЫ!") :
                            (score.reward === 20 ? tr("PERFECT!", "ТОЧНО В ЦЕЛЬ!") : tr("GREAT!", "ОТЛИЧНО!"))) :
                      score.close ? tr("SO CLOSE", "ПОЧТИ!") :
                      score.short ? tr("TOO SHORT", "КОРОТКОВАТО") : tr("TOO LONG", "ДЛИННОВАТО")
                color: ink
            }
        }
        Row {
            visible: won
            anchors.horizontalCenter: parent.horizontalCenter
            y: feedback.y + feedback.height + 5*u
            spacing: 5*u
            Coin { width: 21*u }
            Label { text: "+" + earned + "   +" + experience + " XP" +
                         (promoted ? tr("    Rank ","    Ранг ") + rank.level + "!" : "")
                   font.bold: true; color: ink; font.pixelSize: 15*u }
        }
        Row {
            visible: gameOver
            anchors.horizontalCenter: parent.horizontalCenter
            y: game.height - 67*u
            spacing: 10*u
            Badge {
                unit: u
                width: 125*u
                fill: "#e5ecf6"
                ink: game.ink
                label: tr("Levels","Уровни")
                onTapped: campaign()
            }
            Badge {
                unit: u
                width: 140*u
                fill: "#2866b5"
                label: tr("Try again","Ещё раз")
                onTapped: beginSeries()
            }
        }
        Badge {
            visible: won && !arcade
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
            sourceComponent: panel === "atlas" ? atlasComponent :
                             panel === "series" || panel === "upgrades" ? careerComponent : panelsComponent
        }
        Component { id: atlasComponent; Atlas {} }
        Component { id: panelsComponent; Panels {} }
        Component { id: careerComponent; Career {} }
    }
}
