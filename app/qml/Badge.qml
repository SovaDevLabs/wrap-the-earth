import QtQuick 2.12

Item {
    id: b
    property string label
    property real unit: 1
    property color fill: "#263c60"
    property color ink: "#ffffff"
    property real size: 15
    signal tapped()
    width: 78 * unit
    height: 44 * unit
    scale: touch.pressed ? 0.94 : 1
    opacity: enabled ? 1 : 0.68
    Behavior on scale { NumberAnimation { duration: 80 } }
    Rectangle {
        anchors.centerIn: parent
        color: b.fill
        width: parent.width
        height: parent.height - 6 * b.unit
        radius: height/2
        Label {
            anchors.centerIn: parent
            width: parent.width - b.unit * 12
            horizontalAlignment: Text.AlignHCenter
            color: b.ink
            text: b.label
            font.bold: true
            font.pixelSize: b.size * b.unit
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 8 * b.unit
            maximumLineCount: 1
        }
    }
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: tapped()
    MouseArea { id: touch; anchors.fill: parent; onClicked: b.tapped() }
}
