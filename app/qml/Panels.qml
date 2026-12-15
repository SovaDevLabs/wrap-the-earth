import QtQuick 2.12
import "Rules.js" as Rules

Rectangle {
    id: overlay
    color: "#80202b42"
    readonly property real s: game.u
    readonly property bool menu: game.panel === "menu"
    readonly property bool shop: game.panel === "shop"
    readonly property bool gift: game.panel === "gift"
    MouseArea { anchors.fill: parent; onClicked: game.panel = "" }
    Rectangle {
        width: 308*s
        height: (overlay.menu ? 455 : overlay.shop ? 362 : 296)*s
        radius: 26*s
        color: "#fffbf3"
        anchors.centerIn: parent
        MouseArea { anchors.fill: parent }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 25*s
            font.bold: true
            color: game.ink
            font.pixelSize: 22*s
            text: overlay.menu ? game.tr("Options","Настройки") :
                  overlay.shop ? game.tr("Strings","Нити") : game.tr("Daily gift","Подарок дня")
        }
        Badge {
            anchors.right: parent.right
            anchors.rightMargin: 12*s
            y: 13*s
            width: 41*s
            height: 46*s
            unit: s
            fill: "#e5e9f1"
            ink: game.ink
            size: 23
            label: "×"
            Accessible.name: game.tr("Close", "Закрыть")
            onTapped: game.panel = ""
        }
        Column {
            visible: overlay.menu
            anchors.horizontalCenter: parent.horizontalCenter
            y: 73*s
            spacing: 12*s
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8*s
                Repeater {
                    model: ["English", "Русский"]
                    Badge {
                        unit: s
                        label: modelData
                        width: 125*s
                        fill: index === Number(game.ru) ? "#2866b5" : "#e5e9f1"
                        ink: index === Number(game.ru) ? "white" : game.ink
                        onTapped: prefs.language = index ? "ru" : "en"
                    }
                }
            }
            Badge {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 258*s
                unit: s
                label: prefs.audio ? game.tr("Sound on","Звук включён") : game.tr("Sound off","Звук выключен")
                onTapped: game.toggleSound()
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: game.arcade ? game.tr("Streak","Серия") : game.tr("Choose a level","Выберите уровень")
                font.bold: true
                color: game.ink
                font.pixelSize: 16*s
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !game.arcade
                spacing: 6*s
                Repeater {
                    model: 5
                    Badge {
                        width: 47*s
                        height: 53*s
                        label: String(index+1)
                        unit: s
                        enabled: index <= game.highest
                        fill: game.level === index ? "#2866b5" :
                              game.highest > index || (index === 4 && game.cleared(game.planet) === 5) ? game.green : "#dde4ed"
                        ink: game.level === index || game.highest > index || (index === 4 && game.cleared(game.planet) === 5) ? "white" : game.ink
                        onTapped: game.selectLevel(index)
                    }
                }
            }
            Badge {
                visible: game.arcade
                anchors.horizontalCenter: parent.horizontalCenter
                unit: s
                width: 258*s
                label: game.tr("Back to levels", "К уровням")
                onTapped: game.campaign()
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 260*s
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: game.ink
                font.pixelSize: 14*s
                lineHeight: 1.15
                text: game.arcade ? game.tr("Every 3 hits raise your multiplier. Five in a row restore one life. Miss and you lose a life.",
                      "Каждые 3 попадания повышают множитель. Пять подряд вернут жизнь. Промах стоит одной жизни.") :
                      game.tr("Drag up and release. Aim for one full turn. Earn %1 coins for a win or %2 within 0.5% of the target.",
                              "Потяните нить вверх и отпустите. Цель — один оборот. Награда за победу — %1 монет, за точность до 0,5% — %2.")
                          .arg(10 + 2*prefs.bonus).arg(20 + 2*prefs.bonus)
            }
        }
        Label {
            visible: overlay.menu
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20*s
            font.pixelSize: 11*s
            color: "#52627c"
            horizontalAlignment: Text.AlignHCenter
            text: "Wrap the Earth · SovaDev\n" + game.tr("Images","Снимки") + " · NASA / JPL / USGS"
        }
        Row {
            visible: overlay.shop
            anchors.horizontalCenter: parent.horizontalCenter
            y: 66*s
            spacing: 5*s
            Coin { width: 21*s }
            Label { font.pixelSize: 17*s; color: game.ink; text: prefs.coins; font.bold: true }
        }
        Grid {
            visible: overlay.shop
            anchors.horizontalCenter: parent.horizontalCenter
            y: 108*s
            columns: 3
            spacing: 9*s
            Repeater {
                model: Rules.colors
                Rectangle {
                    id: swatch
                    readonly property bool owned: (prefs.owned & (1 << index)) !== 0
                    width: 80*s
                    height: 83*s
                    radius: 15*s
                    border.width: prefs.skin === index ? 2*s : 0
                    border.color: "#2866b5"
                    color: hit.pressed ? "#dce6f6" : "#eff1f5"
                    Rectangle {
                        width: 34*s
                        height: width
                        radius: width/2
                        color: "transparent"
                        border.color: modelData
                        border.width: 5*s
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 12*s
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.bold: true
                        font.pixelSize: 12*s
                        y: 55*s
                        color: hit.enabled ? game.ink : "#858da3"
                        text: prefs.skin === index ? game.tr("In use","Активна") :
                              swatch.owned ? game.tr("Use","Выбрать") : "$ " + Rules.prices[index]
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        enabled: swatch.owned || prefs.coins >= Rules.prices[index]
                        onClicked: game.choose(index)
                    }
                }
            }
        }
        Label {
            visible: overlay.shop
            anchors.horizontalCenter: parent.horizontalCenter
            y: 308*s
            color: game.ink
            font.pixelSize: 13*s
            text: game.tr("Tap a color to buy or equip it.","Нажмите на цвет для покупки или выбора.")
        }
        Column {
            visible: overlay.gift
            anchors.horizontalCenter: parent.horizontalCenter
            y: 68*s
            spacing: 14*s
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 84*s
                height: width
                source: "../assets/gift.svg"
                sourceSize.width: 300
                sourceSize.height: 300
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: game.giftAvailable ? game.tr("15 coins for you","Вам 15 монет") :
                                           game.tr("Come back tomorrow!","Возвращайтесь завтра!")
                font.bold: true
                color: game.ink
                font.pixelSize: 18*s
            }
            Badge {
                anchors.horizontalCenter: parent.horizontalCenter
                unit: s
                width: 200*s
                label: game.giftAvailable ? game.tr("Collect","Забрать") : game.tr("Back","Назад")
                onTapped: {
                    if (game.giftAvailable) {
                        prefs.gift = game.today
                        prefs.coins += 15
                        game.play(buySfx)
                    }
                    game.panel = ""
                }
            }
        }
    }
}
