import QtQuick 2.12

Row {
    id: row
    property int earned: 0
    property real side: 16
    property bool celebrate: false
    spacing: 1
    Repeater {
        model: 3
        Emblem {
            symbol: "star"
            width: row.side
            tone: index < row.earned ? "#ffd36b" : "#3c5477"
            SequentialAnimation on scale {
                running: row.celebrate && index < row.earned
                NumberAnimation { to: 0.15; duration: 1 }
                PauseAnimation { duration: index*104 + 85 }
                NumberAnimation { to: 1; duration: 285; easing.type: Easing.OutBack }
            }
        }
    }
}
