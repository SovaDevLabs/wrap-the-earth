import QtQuick 2.12

Rectangle {
    id: key
    property string label
    property string glyph
    property color ink: "#f5f8ff"
    property bool strong: false
    property real size: 15
    signal tapped()
    width: 46
    height: 46
    radius: Math.min(16,height*0.36)
    color: strong ? "#54ebcb" : "#1a3051"
    border.width: strong ? 0 : 1
    border.color: "#30496c"
    scale: touch.pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: 85 } }
    Row {
        anchors.centerIn: parent
        spacing: key.label && key.glyph ? 6 : 0
        Emblem {
            visible: !!key.glyph
            anchors.verticalCenter: parent.verticalCenter
            symbol: key.glyph
            width: key.label ? 21 : 26
            tone: key.strong ? "#09283b" : key.ink
        }
        Label {
            visible: !!key.label
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, key.width - (key.glyph ? 37 : 14))
            font.pixelSize: key.size
            font.bold: true
            color: key.strong ? "#09283b" : key.ink
            text: key.label
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 10
            maximumLineCount: 1
            horizontalAlignment: Text.AlignHCenter
        }
    }
    Accessible.role: Accessible.Button
    Accessible.name: key.label
    Accessible.onPressAction: tapped()
    MouseArea { id: touch; anchors.fill: parent; onClicked: key.tapped() }
}
