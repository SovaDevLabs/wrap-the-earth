import QtQuick 2.12

Rectangle {
    width: 24
    height: width
    radius: width/2
    border.width: width * 0.085
    border.color: "#ed9e18"
    gradient: Gradient {
        GradientStop { position: 0; color: "#fff395" }
        GradientStop { position: 1; color: "#ffc738" }
    }
    Label {
        anchors.centerIn: parent
        color: "#b46b0f"
        font.bold: true
        font.pixelSize: parent.width * 0.68
        text: "$"
    }
}
