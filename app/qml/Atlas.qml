import QtQuick 2.12
import "Planets.js" as Planets

Rectangle {
    id: atlas
    color: "#89202b42"
    readonly property real s: game.u
    MouseArea { anchors.fill: parent; onClicked: game.panel = "" }
    Rectangle {
        anchors.centerIn: parent
        width: 326*s
        height: 471*s
        radius: 25*s
        color: "#fffbf3"
        MouseArea { anchors.fill: parent }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 23*s
            text: game.tr("Solar System", "Солнечная система")
            color: game.ink
            font.pixelSize: 20*s
            font.bold: true
        }
        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 67*s
            columns: 2
            spacing: 9*s
            Repeater {
                model: 8
                Rectangle {
                    id: planetCard
                    width: 143*s
                    height: 76*s
                    radius: 16*s
                    color: hit.pressed ? "#d4e5fc" : game.planet === index ? "#e4efff" : "#eef0f4"
                    border.width: game.planet === index ? 1.5*s : 0
                    border.color: "#386cc0"
                    property int planetIndex: index
                    Planet {
                        width: 42*s
                        height: width
                        x: 8*s
                        anchors.verticalCenter: parent.verticalCenter
                        index: planetCard.planetIndex
                    }
                    Column {
                        x: 56*s
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4*s
                        Label {
                            font.pixelSize: 15*s
                            width: 80*s
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 12*s
                            color: game.ink
                            font.bold: true
                            text: Planets.list[index][game.ru ? 1 : 0]
                        }
                        Row {
                            spacing: 3*s
                            Repeater {
                                model: 5
                                Rectangle {
                                    width: 11*s; height: 5*s; radius: height/2
                                    color: game.cleared(planetCard.planetIndex) > index ? game.green : "#c2cadd"
                                }
                            }
                        }
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        onClicked: game.visit(index)
                    }
                }
            }
        }
        Badge {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 410*s
            unit: s
            width: 172*s
            label: game.tr("Back","Назад")
            onTapped: game.panel = ""
        }
    }
}
