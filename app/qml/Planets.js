// Source square (in pixels) fitting the circular game boundary.
var list = [
    ["Mercury", "Меркурий", "Меркурия", "Mercury", 248, 24, 528, 0.76],
    ["Venus", "Венера", "Венеры", "Venus", 54, 54, 916, 0.97],
    ["Earth", "Земля", "Земли", "BlueMarble", 14, 15, 510, 1],
    ["Mars", "Марс", "Марса", "Mars", 4, 4, 1016, 0.89],
    ["Jupiter", "Юпитер", "Юпитера", "Jupiter", 35, 34, 772, 1.08],
    ["Saturn", "Сатурн", "Сатурна", "Saturn", 155, 317, 560, 0.96],
    ["Uranus", "Уран", "Урана", "Uranus", 110, 107, 798, 0.93],
    ["Neptune", "Нептун", "Нептуна", "Neptune", 62, 90, 862, 0.91]
]
function title(index, ru) {
    if (ru) return "ВОКРУГ " + list[index][2].toUpperCase()
    return "WRAP " + (index === 2 ? "THE " : "") + list[index][0].toUpperCase()
}

function paint(ctx, image, index, x, y, r) {
    var p = list[index]
    ctx.save()
    ctx.beginPath()
    ctx.arc(x, y, r, 0, Math.PI * 2)
    ctx.clip()
    if (index === 5) {
        ctx.translate(x,y)
        ctx.rotate(-70*Math.PI/180)
        x = y = 0
    }
    ctx.drawImage(image, p[4], p[5], p[6], p[6], x-r, y-r, 2*r, 2*r)
    ctx.restore()
}
