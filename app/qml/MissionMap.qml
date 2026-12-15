import QtQuick 2.12
import "Journey.js" as Journey
import "Planets.js" as Planets

Item {
    id: map
    property var controller
    readonly property var f: controller
    readonly property bool daily: f.daily
    readonly property bool locked: !daily && f.place > f.reach
    readonly property int indexOnMap: daily ? f.route[0].stage : f.place
    readonly property int completed: Journey.count(f.progress, daily ? 0 : f.place*3, 3, true)
    readonly property real split: height - 315
    readonly property real slack: (height-630)
    function move(step) {
        if (daily) return
        f.place = (f.place+step+8)%8
        if (!locked) f.profile.port = f.place
        f.sound("start")
    }
    Row {
        x: 18; y: 17; spacing: 6
        Emblem { width: 21; symbol: "star"; tone: "#ffd36b" }
        Label {
            text: f.total + " / 72"
            font.bold: true; color: "#f5f8ff"; font.pixelSize: 15
            anchors.verticalCenter: parent.verticalCenter
        }
        Item {width: 4; height: 1}
        Coin { width: 20; anchors.verticalCenter: parent.verticalCenter }
        Label {
            text: f.profile.coins
            font.bold: true; color: "#f5f8ff"; font.pixelSize: 15
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    PilotButton {
        x: 193; y: 7; height: 43; width: 97
        label: f.t("Modules","Модули")
        ink: "#95f7de"
        size: 14
        onTapped: f.popup = "hangar"
    }
    PilotButton {
        x: 299; y: 7; glyph: "gear"
        Accessible.name: f.t("Settings","Настройки")
        onTapped: f.popup = "settings"
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 54 + slack*0.12
        text: daily ? f.t("DAILY ROUTE","МАРШРУТ ДНЯ") :
              f.t("EXPEDITION","ЭКСПЕДИЦИЯ") + "    0" + (f.place+1) + " / 08"
        font.letterSpacing: 1.8
        font.bold: true; color: daily ? "#ffd36b" : "#71e5d7"; font.pixelSize: 12
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 72 + slack*0.13
        font.bold: true; color: "#f5f8ff"; font.pixelSize: 31
        text: daily ? (Journey.qualifies(f.progress) ? f.t("Bonus earned","Бонус получен") :
                       f.t("Win 60 coins","Выиграй 60 монет")) : f.worldName(f.place)
    }
    World {
        id: planetView
        width: 320; x: 20; y: 111+slack*0.13
        height: split-y-49
        planetIndex: Journey.order[map.indexOnMap]
        daily: map.daily
        diameter: Math.min(179, height*0.88) * (planetIndex === 5 ? 0.77 : 1)
        moving: f.active && !map.locked
        locked: map.locked
        onNavigate: map.move(direction)
    }
    Repeater {
        model: 2
        PilotButton {
            visible: !map.daily
            x: index ? 296 : 18
            y: planetView.y+planetView.height/2-height/2
            ink: "#d0e7ff"
            glyph: index ? "next" : "back"
            Accessible.name: index ? f.t("Next planet","Следующая планета") :
                                     f.t("Previous planet","Предыдущая планета")
            onTapped: map.move(index ? 1 : -1)
        }
    }
    Row {
        visible: !daily
        y: split-46; spacing: 5
        anchors.horizontalCenter: parent.horizontalCenter
        Repeater {
            model: 8
            Rectangle {
                width: index===f.place ? 21 : 6
                height: 6
                radius: 3
                color: f.place===index ? "#54ebcb" :
                       Journey.count(f.profile.medals,3*index,3,false)===9 ? "#ffd36b" :
                       index<=f.reach ? "#91aacc" : "#374c6e"
            }
        }
    }
    Label {
        y: split-30
        x: 13; width: 334
        horizontalAlignment: Text.AlignHCenter
        font.bold: true; font.pixelSize: 13
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; maximumLineCount: 1
        color: locked ? "#ffd36b" : "#c2d6ee"
        text: daily ? f.t("Finish all three with 6 stars in total", "Пройди все три и набери 6 звёзд в сумме") :
              locked ? f.t("Return to ", "Вернись на планету ") + f.worldName(f.reach) :
              f.total === 72 ? f.t("All 72 stars collected!", "Собраны все 72 звезды!") :
              completed<2 && f.place<7 ? f.t("Clear any two", "Пройди любые два") + "   " + completed + "/2   ·   " + f.worldName(f.place+1) :
              completed===3 ? f.t("Best stars on this planet  ", "Звёзды на планете  ") +
                              Journey.count(f.progress,3*f.place,3,false) + " / 9" :
              f.t("Complete all three missions","Пройди все три задания")
    }
    Column {
        x: 16; y: split
        spacing: 9
        Repeater {
            model: 3
            Rectangle {
                id: card
                readonly property int slot: map.daily ? index : 3*f.place+index
                readonly property int mode: map.daily ? f.route[index].activity : index
                readonly property color tint: Journey.tones[mode]
                width: 328; height: 66; radius: 18
                color: tap.pressed ? "#233f66" : "#192f51"
                border.width: 1
                border.color: tap.pressed ? tint : "#324c73"
                opacity: map.locked ? 0.60 : 1
                scale: tap.pressed ? 0.975 : 1
                Behavior on scale { NumberAnimation { duration: 80 } }
                Rectangle {
                    x: 12; y: 10
                    width: 46; height: 46; radius: 15
                    color: ["#124650","#483643","#35355c"][card.mode]
                    Emblem {
                        width: 37
                        anchors.centerIn: parent
                        symbol: Journey.activities[card.mode]
                        tone: card.tint
                    }
                }
                Label {
                    x: 70; y: 11
                    font.pixelSize: 18; font.bold: true
                    color: "#f5f8ff"
                    text: f.name(card.mode)
                }
                Label {
                    x: 70; y: 36
                    width: 181
                    font.pixelSize: 13; color: "#b7cde6"
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; maximumLineCount: 1
                    text: map.daily ? f.worldName(f.route[index].stage) : f.prompt(card.mode)
                }
                Medals {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 13
                    earned: Journey.medals(f.progress,card.slot)
                    side: 17
                }
                MouseArea {
                    id: tap
                    anchors.fill: parent
                    onClicked: {
                        if (map.locked) map.move(f.reach-f.place)
                        else f.launch(card.slot)
                    }
                }
            }
        }
    }
    Row {
        x: 16; y: map.height - 77
        spacing: 10
        PilotButton {
            width: 178; height: 52
            ink: daily ? "#54ebcb" : "#ffd36b"
            glyph: daily ? "back" : "today"
            label: daily ? f.t("Expedition","Экспедиция") : f.t("Daily route","Маршрут дня")
            onTapped: {
                f.refreshDate()
                f.daily=!daily
                f.sound("start")
            }
        }
        PilotButton {
            width: 140; height: 52
            glyph: "classic"
            label: f.t("Classic","Классика")
            onTapped: f.classic()
        }
    }
}
