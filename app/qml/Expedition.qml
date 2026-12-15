import QtQuick 2.12
import "Journey.js" as Journey
import "Planets.js" as Planets
import "Arcade.js" as Arcade

Item {
    id: flight
    objectName: "expedition"
    property var profile
    property bool foreground
    signal classic()
    signal sound(string name)
    signal toggleAudio()
    readonly property bool ru: profile.language === "ru"
    readonly property real unit: Math.min(width/360, height/630)
    readonly property real pageHeight: Math.min(780, height/Math.max(0.01,unit))
    readonly property int reach: Journey.reached(profile.medals)
    readonly property int total: Journey.count(profile.medals,0,24,false)
    readonly property string progress: daily ? profile.dailyMedals : profile.medals
    enabled: foreground
    readonly property bool active: foreground && !popup && !pending && visible
    readonly property int mode: mission < 0 ? 0 : daily ? route[mission].activity : mission % 3
    readonly property int stage: mission < 0 ? 0 : daily ? route[mission].stage : Math.floor(mission/3)
    property int place: 0
    property int mission: -1
    property bool daily: false
    property string popup: ""
    property bool pending: false
    property var route: Journey.route(new Date())
    property var result: null
    property string sessionDate
    property bool expired: false
    property int nextMission: -1
    property bool newRank: false

    function t(en, rus) { return ru ? rus : en }
    function worldName(index) {
        return Planets.list[Journey.order[index]][ru ? 1 : 0]
    }
    function name(kind) {
        return [t("Orbit", "Орбита"),t("Gravity", "Гравитация"),t("Constellation", "Созвездие")][kind]
    }
    function prompt(kind) {
        return [t("Switch lanes for crystals", "Лови кристаллы на лету"),
                t("Curve a shot into the portal", "Запусти зонд в портал"),
                t("Trace each link once", "Соедини звёзды")][kind]
    }
    function refreshDate() {
        var now = new Date()
        var date = Qt.formatDate(now, "yyyy-MM-dd")
        var midnight = new Date(now.getFullYear(), now.getMonth(), now.getDate()+1)
        // Check for clock changes while the daily map stays open. Schedule
        // the last wake-up for local midnight, including short or long days.
        rollover.interval = Math.max(100, Math.min(60000, midnight.getTime()-now.getTime()+10))
        // A mission already in flight belongs to the day it was launched.
        // Leave its layout and medals untouched until we show the map again.
        expired = daily && mission >= 0 && date !== sessionDate
        if (mission >= 0) return
        if (date !== sessionDate) {
            sessionDate = date
            route = Journey.route(now)
        }
        if (profile.dailyDate !== sessionDate) {
            profile.dailyMedals = "000"
            profile.dailyDate = sessionDate
        }
    }
    function moduleTap(i) {
        var purchase = Journey.equip(i,profile.coins,profile.gear,profile.equipped)
        if (!purchase) return
        profile.coins = purchase.coins
        profile.gear = purchase.gear
        profile.equipped = purchase.equipped
        profile.sync()
        sound("buy")
    }
    function launch(slot) {
        if (!foreground || slot < 0 || slot >= progress.length || (!daily && Math.floor(slot/3) > reach)) return
        if (daily) refreshDate()
        if (expired) {
            returnToMap()
            return
        }
        pending = false
        finishDelay.stop()
        field.source = ""
        popup = ""
        mission = slot
        if (!daily) {
            place = stage
            profile.port = place
        }
        field.setSource(Journey.activities[mode]+".qml", {
            "stage": stage, "planetIndex": Journey.order[stage], "ru": ru,
            "enhanced": (profile.equipped & (1<<mode)) !== 0
        })
        sound("start")
    }
    function returnToMap() {
        finishDelay.stop()
        field.source = ""
        pending = false
        mission = -1
        popup = ""
        refreshDate()
    }
    function done(stars) {
        if (mission < 0 || !active) return
        pending = true
        if (daily) refreshDate()
        if (stars) {
            var rankBefore = Arcade.rank(profile.xp).level
            result = Journey.complete(progress,mission,stars,daily,profile.bonus)
            if (daily) profile.dailyMedals = result.scores
            else profile.medals = result.scores
            profile.coins += result.coins
            profile.xp += result.xp
            newRank = Arcade.rank(profile.xp).level > rankBefore
            nextMission = Journey.suggest(result.scores,mission,daily)
            profile.sync()
            sound("success")
        } else {
            result = null
            nextMission = -1
        }
        finishDelay.restart()
    }
    function back() {
        if (!foreground || pending) return
        if (popup === "settings" || popup === "pause" || popup === "hangar") popup = ""
        else if (mission >= 0) {
            if (popup === "result") returnToMap()
            else popup = "pause"
        } else if (daily) daily = false
        else popup = "settings"
    }
    Component.onCompleted: {
        place = Math.max(0,Math.min(profile.port,reach))
        refreshDate()
    }
    onForegroundChanged: {
        if (!foreground && !popup && !pending && mission >= 0) popup = "pause"
        if (foreground) refreshDate()
    }
    Timer {
        id: rollover
        objectName: "dailyRollover"
        running: flight.daily && flight.foreground
        repeat: true
        onTriggered: flight.refreshDate()
    }
    Timer {
        id: finishDelay
        interval: 500
        onTriggered: { flight.popup="result"; flight.pending=false }
    }

    Sky { anchors.fill: parent }
    Item {
        width: 360
        height: flight.pageHeight
        anchors.centerIn: parent
        scale: flight.unit
        Loader {
            anchors.fill: parent
            active: flight.mission < 0
            sourceComponent: Component { MissionMap { controller: flight } }
        }
        Item {
            anchors.fill: parent
            visible: flight.mission >= 0
            PilotButton {
                x: 15; y: 13
                glyph: "back"
                Accessible.name: flight.t("Return to map","К карте")
                onTapped: if (flight.active) flight.returnToMap()
            }
            PilotButton {
                x: 299; y: 13
                glyph: "pause"
                Accessible.name: flight.t("Pause","Пауза")
                onTapped: if (flight.active) flight.popup="pause"
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 16
                font.pixelSize: 13; font.bold: true
                color: Journey.tones[flight.mode]
                text: flight.worldName(flight.stage).toUpperCase() + "   /   " + (flight.stage+1) + " · 8"
                font.letterSpacing: 1.15
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 35
                font.bold: true; font.pixelSize: 23
                color: "#f5f8ff"
                text: flight.name(flight.mode)
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 78 + (parent.height-630)*0.1
                width: 322
                horizontalAlignment: Text.AlignHCenter
                color: "#afc5e1"; font.pixelSize: 14
                fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; maximumLineCount: 1
                text: flight.mode === 0 ? flight.t("Each remaining life earns a star","За каждую жизнь на финише — звезда") :
                      flight.mode === 1 ? flight.t("Aim for the center in three launches","Три звезды за попадание в центр с трёх попыток") :
                      flight.t("Light every link without repeating one","Зажги все линии без повторов")
            }
            MouseArea {
                anchors.fill: parent
                z: -1
                enabled: flight.active && flight.mode===0 && !!field.item
                onPressed: field.item.changeOrbit()
            }
            Loader {
                id: field
                x: 8
                y: (parent.height-414)/2 + 5
                onLoaded: {
                    item.solved.connect(flight.done)
                    if (flight.mode === 0) item.failed.connect(function(){flight.done(0)})
                    item.effect.connect(flight.sound)
                    item.paused = Qt.binding(function() {return !flight.active})
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height-59
                spacing: 9
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: flight.t("Personal best", "Лучший результат")
                    color: "#afc5e1"; font.pixelSize: 13; font.bold: true
                }
                Medals { earned: Journey.medals(flight.progress,flight.mission); side: 20 }
            }
        }
        Loader {
            anchors.fill: parent
            active: flight.popup === "hangar"
            sourceComponent: Component { Hangar { f: flight } }
        }
        Loader {
            anchors.fill: parent
            active: flight.popup !== "" && flight.popup !== "hangar"
            sourceComponent: Component { FlightDialog { f: flight } }
        }
    }
}
