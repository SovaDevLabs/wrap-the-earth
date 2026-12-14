import QtQuick 2.12
import "Arcade.js" as Arcade

Rectangle {
    id: box
    color: "#89202b42"
    readonly property real s: game.u
    readonly property bool intro: game.panel === "series"
    MouseArea { anchors.fill: parent; onClicked: game.panel = "" }
    Rectangle {
        anchors.centerIn: parent
        width: 322*s
        height: (box.intro ? 392 : 452)*s
        radius: 25*s
        color: "#fffbf3"
        MouseArea { anchors.fill: parent }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 22*s
            text: box.intro ? game.tr("Streak","Серия") : game.tr("Upgrades","Улучшения")
            font.bold: true
            color: game.ink
            font.pixelSize: 24*s
        }
        Badge {
            anchors.right: parent.right
            anchors.rightMargin: 13*s
            y: 12*s
            width: 42*s; height: 48*s; unit: s
            fill: "#e5e9f1"
            ink: game.ink
            label: "×"; size: 23
            Accessible.name: game.tr("Close", "Закрыть")
            onTapped: game.panel = ""
        }
        Column {
            visible: box.intro
            anchors.horizontalCenter: parent.horizontalCenter
            y: 66*s
            spacing: 11*s
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 16*s
                color: "#2866b5"
                font.bold: true
                text: game.tr("Best score   ","Рекорд   ") + prefs.personalBest
            }
            Repeater {
                model: 3
                Row {
                    spacing: 11*s
                    Rectangle {
                        width: 40*s
                        height: width
                        radius: width/2
                        color: ["#ffe4e6","#e3ecff","#e1f3eb"][index]
                        Label {
                            anchors.centerIn: parent
                            font.pixelSize: 17*s
                            font.bold: true
                            color: [game.red,"#2866b5",game.green][index]
                            text: ["♥", "×5", "+1"][index]
                        }
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 223*s
                        wrapMode: Text.WordWrap
                        font.pixelSize: 14*s
                        color: game.ink
                        text: [
                            game.tr("A miss costs a life. The target tightens every three rounds.",
                                    "Промах стоит жизни. Допуск сужается каждые три раунда."),
                            game.tr("Three hits in a row raise your multiplier, up to ×5.",
                                    "Каждые три попадания повышают множитель до ×5."),
                            game.tr("Five hits without a miss restore a life.",
                                    "Пять попаданий подряд возвращают одну жизнь.")
                        ][index]
                    }
                }
            }
        }
        Badge {
            visible: box.intro
            anchors.horizontalCenter: parent.horizontalCenter
            y: 270*s
            width: 254*s; height: 54*s; unit: s
            fill: "#2866b5"
            label: prefs.savedRun ? game.tr("Continue streak","Продолжить серию") :
                                    game.tr("Start streak","Начать серию") + "   " + (3+prefs.lives) + " ♥"
            onTapped: game.beginSeries()
        }
        Badge {
            visible: box.intro
            anchors.horizontalCenter: parent.horizontalCenter
            y: 326*s
            width: 254*s; unit: s
            label: game.tr("Upgrades","Улучшения")
            fill: "#e5ecf6"
            ink: game.ink
            onTapped: game.panel = "upgrades"
        }
        Row {
            visible: !box.intro
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6*s
            y: 65*s
            Coin { width: 20*s }
            Label {
                text: prefs.coins + game.tr("      Rank ", "      Ранг ") + game.rank.level + "   ·   " +
                      game.rank.current + "/" + game.rank.needed + " XP"
                color: game.ink
                font.pixelSize: 14*s
                font.bold: true
            }
        }
        Column {
            visible: !box.intro
            anchors.horizontalCenter: parent.horizontalCenter
            y: 100*s
            spacing: 10*s
            Repeater {
                model: 3
                Rectangle {
                    id: card
                    readonly property int tier: game.upgrades[index]
                    readonly property int cost: Arcade.price(index,tier)
                    readonly property int requiredLevel: Arcade.requiredRank(index,tier)
                    readonly property bool unlocked: game.rank.level >= requiredLevel
                    width: 294*s
                    height: 89*s
                    color: "#ecf1f8"
                    radius: 15*s
                    Column {
                        x: 12*s
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4*s
                        Label {
                            text: [game.tr("Extra life","Запас жизни"),game.tr("Combo shield","Щит комбо"),
                                   game.tr("Coin bonus","Бонус монет")][index] + "  " + card.tier + "/3"
                            font.pixelSize: 15*s
                            font.bold: true
                            color: game.ink
                        }
                        Label {
                            width: 174*s
                            font.pixelSize: 12*s
                            color: "#4b5c77"
                            wrapMode: Text.WordWrap
                            text: [game.tr("+1 starting life per tier","+1 жизнь в начале серии"),
                                   game.tr("Keep your combo after a miss","Сохраните комбо при промахе"),
                                   game.tr("+2 coins per win, in both modes","+2 монеты за победу в обоих режимах")][index]
                        }
                    }
                    Badge {
                        unit: s
                        width: 91*s
                        anchors.right: parent.right
                        anchors.rightMargin: 10*s
                        anchors.verticalCenter: parent.verticalCenter
                        enabled: card.tier < 3 && card.unlocked && prefs.coins >= card.cost
                        fill: enabled ? "#2866b5" : "#404f68"
                        label: card.tier >= 3 ? game.tr("Max","Макс.") :
                               card.unlocked ? "$ " + card.cost : game.tr("Rank ","Ранг ") + card.requiredLevel
                        onTapped: game.purchase(index)
                    }
                }
            }
        }
        Label {
            visible: !box.intro
            anchors.horizontalCenter: parent.horizontalCenter
            y: 397*s
            width: 275*s
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            color: "#50617b"
            font.pixelSize: 13*s
            text: game.tr("New lives and shields take effect when you start a fresh streak.",
                          "Дополнительные жизни и щиты появятся в начале новой серии.")
        }
    }
}
