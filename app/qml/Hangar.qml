import QtQuick 2.12
import "Journey.js" as Journey

Item {
    id: hangar
    property var f
    Rectangle {
        anchors.centerIn: parent
        width: Math.max(360, f.width/f.unit)
        height: Math.max(hangar.height, f.height/f.unit)
        color: "#e0040c1c"
        MouseArea { anchors.fill: parent }
    }
    Rectangle {
        anchors.centerIn: parent
        width: 328; height: 505; radius: 25
        color: "#122644"
        border.width: 1; border.color: "#365579"
        Label {
            x: 19; y: 23
            color: "#f5f8ff"; font.pixelSize: 23; font.bold: true
            text: f.t("Modules", "Модули")
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 21
            y: 25; spacing: 6
            Coin { width: 22 }
            Label { text: f.profile.coins; font.pixelSize: 18; font.bold: true; color: "#ffd36b" }
        }
        Label {
            x: 19; y: 61; width: 290; height: 41
            text: f.t("Buy once with game coins. Tap an installed module to switch it on or off.",
                      "Купи модуль один раз за игровые монеты. Нажми ещё раз, чтобы отключить его.")
            color: "#afc5e1"; font.pixelSize: 13; wrapMode: Text.WordWrap
        }
        Column {
            x: 12; y: 115; spacing: 9
            Repeater {
                model: 3
                Rectangle {
                    id: row
                    readonly property int price: Journey.prices[index]
                    readonly property bool owned: (f.profile.gear & (1<<index)) !== 0
                    readonly property bool equipped: (f.profile.equipped & (1<<index)) !== 0
                    width: 304; height: 92; radius: 16
                    color: "#1d3659"
                    Emblem {
                        x: 8; y: 10; width: 27
                        tone: Journey.tones[index]
                        symbol: Journey.activities[index]
                    }
                    Label {
                        x: 41; y: 12; width: 246
                        font.bold: true; font.pixelSize: 16
                        color: Journey.tones[index]
                        text: [f.t("Orbit shield","Орбитальный щит"),
                               f.t("Trajectory radar","Радар траектории"),
                               f.t("Star scanner","Сканер звёзд")][index]
                    }
                    Label {
                        x: 12; y: 38; width: 187; height: 47
                        color: "#dce9ff"; font.pixelSize: 12
                        verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.WordWrap
                        text: [f.t("Absorb the first impact on each orbit mission.",
                                   "Защищает от первого удара на каждой трассе."),
                               f.t("See half a second further along your probe’s path.",
                                   "Показывает путь зонда на полсекунды дальше."),
                               f.t("Mark moves that will lead to a dead end.",
                                   "Отмечает ходы, которые приведут в тупик.")][index]
                    }
                    PilotButton {
                        x: 207; y: 36; width: 86; height: 45
                        opacity: enabled ? 1 : 0.62
                        strong: row.equipped
                        ink: row.owned ? "#dce9ff" : "#ffd36b"
                        label: row.owned ? (row.equipped ? f.t("On","Вкл.") : f.t("Off","Выкл.")) :
                               f.t("Buy ","Купить ") + row.price
                        enabled: row.owned || f.profile.coins >= row.price
                        size: 13
                        onTapped: f.moduleTap(index)
                    }
                }
            }
        }
        PilotButton {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 427; width: 282; height: 53
            label: f.t("Back to map","К карте")
            onTapped: f.popup = ""
        }
    }
}
