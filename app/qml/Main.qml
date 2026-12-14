import QtQuick 2.12

Rectangle {
    id: root
    width: 360
    height: 640
    color: "#fffbf3"
    Loader {
        id: loader
        anchors.fill: parent
        focus: true
    }
    Component.onCompleted: {
        Qt.application.name = "wraptheearth.sovadev"
        Qt.application.organization = Qt.application.name
        loader.source = "Game.qml"
    }
}
