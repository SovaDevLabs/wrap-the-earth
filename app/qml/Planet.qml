import QtQuick 2.12
import "Planets.js" as Planets

Canvas {
    id: planet
    property int index: 2
    readonly property url picture: Qt.resolvedUrl("../assets/" + Planets.list[index][3] + ".jpg")
    property url lastImage
    property bool rings: index === 5
    antialiasing: true
    function load() {
        if (lastImage == picture) return
        if (lastImage) unloadImage(lastImage)
        lastImage = picture
        loadImage(picture)
        requestPaint()
    }
    Component.onCompleted: load()
    onPictureChanged: if (available) load()
    onImageLoaded: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        if (lastImage != picture) load()
        var ctx = getContext("2d")
        ctx.clearRect(0,0,width,height)
        if (!isImageLoaded(picture)) return
        var r = Math.min(width,height)/2
        Planets.paint(ctx,picture,index,width/2,height/2,r)
    }
}
