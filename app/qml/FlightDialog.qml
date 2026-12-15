import QtQuick 2.12
import "Journey.js" as Journey
import "Arcade.js" as Arcade

Item {
    id: dialog
    property var f
    readonly property bool settings: f.popup==="settings"
    readonly property bool pause: f.popup==="pause"
    readonly property bool victory: f.popup==="result" && !!f.result
    readonly property var outcome: f.result
    readonly property var rank: Arcade.rank(f.profile.xp)
    function title() {
        if (settings) return f.t("Settings","Настройки")
        if (pause) return f.t("Paused","Пауза")
        if (!victory) return f.t("Out of lives","Жизни закончились")
        if (outcome.perfect) return f.t("All 72 stars!","Все 72 звезды!")
        if (outcome.cleared) return f.t("All 24 missions!","Все 24 задания!")
        if (outcome.prize) return f.t("Daily bonus!","Бонус дня!")
        return outcome.stars === 3 ? f.t("Perfect flight!","Высший класс!") :
                                     f.t("Mission complete","Задание выполнено")
    }
    function details() {
        if (!victory) return f.t("Tap just before a crystal to change orbits. Keep clear of the red rocks.",
                                "Смени орбиту перед кристаллом. Держись подальше от красных астероидов.")
        if (outcome.perfect) return f.t("The whole sky is yours. Try today's route.", "Все планеты пройдены на три звезды. Попробуй маршрут дня.")
        if (outcome.cleared) return f.t("All worlds explored. Now collect the remaining stars.", "Все планеты исследованы. Осталось собрать недостающие звёзды.")
        if (outcome.prize) return f.t("All three stops cleared. 60 bonus coins included!", "Все три задания пройдены. В награде уже есть 60 бонусных монет!")
        if (outcome.opened) return f.t("New destination unlocked","Открыта новая планета") + " · " + f.worldName(f.stage+1)
        if (f.newRank) return f.t("New rank  ","Новый ранг  ") + rank.level
        if (outcome.stars === 3) return f.t("All three stars on this mission!","Все три звезды за задание!")
        return [f.t("Keep all three lives for a perfect score.","Сохрани все три жизни, чтобы получить три звезды."),
                f.t("For three stars, hit the center within three launches.","Для трёх звёзд попади в центр за три запуска."),
                f.t("Try again without hints or undoing any moves.","Попробуй пройти без подсказок и отмены ходов.")][f.mode]
    }
    Rectangle {
        anchors.centerIn: parent
        width: Math.max(360, f.width/f.unit)
        height: Math.max(dialog.height, f.height/f.unit)
        color: "#d0040c1c"
        MouseArea { anchors.fill: parent }
    }
    Rectangle {
        anchors.centerIn: parent
        width: 316
        height: settings ? 362 : (pause ? 300 : 380) - (f.expired ? 66 : 0)
        radius: 26
        color: "#132746"
        border.width: 1
        border.color: "#395476"
        scale: 1
        NumberAnimation on scale { from: 0.9; to: 1; duration: 185; easing.type: Easing.OutCubic }
        Label {
            y: 25; width: 292; x:12
            horizontalAlignment: Text.AlignHCenter
            color: "#f5f8ff"
            font.bold: true; font.pixelSize: 24
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; maximumLineCount: 1
            text: dialog.title()
        }
        Column {
            visible: dialog.settings
            anchors.horizontalCenter: parent.horizontalCenter
            y: 73; spacing: 12
            Row {
                spacing: 8
                PilotButton {
                    width: 130; label: "English"; strong: !f.ru
                    onTapped: f.profile.language = "en"
                }
                PilotButton {
                    width: 130; label: "Русский"; strong: f.ru
                    onTapped: f.profile.language = "ru"
                }
            }
            PilotButton {
                width: 268
                label: f.profile.audio ? f.t("Sound on","Звук включён") : f.t("Sound off","Звук выключен")
                onTapped: f.toggleAudio()
            }
            Label {
                width: 268; height: 83
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: 14; color: "#afc5e1"
                wrapMode: Text.WordWrap
                text: f.t("Rank ","Ранг ") + rank.level + "   ·   " + rank.current + " / " + rank.needed + " XP\n" +
                      f.t("Spend coins on modules, or on string colors and upgrades in Classic.",
                          "Монеты открывают модули, а в «Классике» — цвета нити и улучшения.")
            }
            PilotButton {
                width: 268; strong: true
                label: f.t("Done","Готово")
                onTapped: f.popup = ""
            }
        }
        Column {
            visible: dialog.pause
            anchors.horizontalCenter: parent.horizontalCenter
            y: 76; spacing: 13
            PilotButton { width: 258; height: 53; strong: true; label: f.t("Resume","Продолжить"); onTapped: f.popup = "" }
            PilotButton { visible: !f.expired; width: 258; height: 53; label: f.t("Restart mission","Начать заново"); onTapped: f.launch(f.mission) }
            PilotButton {
                width: 258; height: 53
                label: f.expired ? f.t("Today's route","К маршруту на сегодня") : f.t("Return to map","К карте")
                onTapped: f.returnToMap()
            }
        }
        Item {
            anchors.fill: parent
            visible: f.popup === "result"
            Medals {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 65; side: 55
                earned: dialog.victory ? dialog.outcome.stars : 0
                celebrate: dialog.victory
            }
            Label {
                y: 128; x: 23; width: 270; height: 62
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                color: "#c5d6ef"; font.pixelSize: 15; wrapMode: Text.WordWrap
                text: dialog.details()
            }
            Row {
                visible: dialog.victory
                anchors.horizontalCenter: parent.horizontalCenter
                y: 197; spacing: 6
                Coin { width: 22 }
                Label {
                    font.pixelSize: 17; font.bold: true; color: "#ffd36b"
                    text: dialog.victory ? "+" + dialog.outcome.coins : ""
                }
                Item {width: 8; height: 1}
                Label {
                    font.pixelSize: 17; font.bold: true; color: "#54ebcb"
                    text: dialog.victory ? "+" + dialog.outcome.xp + " XP" : ""
                }
            }
            PilotButton {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 239; width: 266; height: 53; strong: true
                label: f.expired ? f.t("Today's route","К маршруту на сегодня") :
                       !dialog.victory ? f.t("Try again","Ещё раз") :
                       dialog.outcome.opened ? f.t("Next  ·  ","Дальше  ·  ") + f.worldName(f.stage+1) :
                       f.nextMission<0 ? f.t("Return to map","К карте") :
                       f.t("Next  ·  ","Дальше  ·  ") + f.name(f.daily ? f.route[f.nextMission].activity : f.nextMission%3)
                onTapped: {
                    if (f.expired) f.returnToMap()
                    else if (!dialog.victory) f.launch(f.mission)
                    else if (dialog.outcome.opened) {
                        f.profile.port = f.stage+1
                        f.place = f.profile.port
                        f.returnToMap()
                    } else if (f.nextMission<0) f.returnToMap()
                    else f.launch(f.nextMission)
                }
            }
            Row {
                y: 303
                visible: !f.expired
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 9
                PilotButton {
                    visible: dialog.victory
                    width: 128; glyph: "retry"; label: f.t("Replay","Повтор")
                    onTapped: f.launch(f.mission)
                }
                PilotButton {
                    width: dialog.victory ? 128 : 266
                    label: f.t("Map","К карте")
                    onTapped: f.returnToMap()
                }
            }
        }
    }
}
