// Coordinates are in playfield units. The same fixed step drives the dotted
// prediction, the flight and the tests, independently of display refresh rate.
var dt = 1 / 120
var maxPull = 104
var levels = [
    // Probe, planet, radius, GM (millions), gate, capture radius, rocks.
    [94, 232, 184, 185, 48, 2.45, 164, 70, 25, []],
    [248, 231, 153, 170, 45, 2.98, 113, 69, 23, []],
    [104, 239, 157, 151, 51, 3.62, 265, 126, 22, [[66, 146, 19]]],
    [216, 99, 167, 193, 36, 2.08, 81, 255, 21, [[243, 244, 22]]],
    [81, 170, 183, 166, 58, 4.12, 281, 145, 22, [[163, 62, 16]]],
    [228, 238, 166, 155, 51, 3.21, 107, 57, 21, [[69, 203, 19], [250, 80, 14]]],
    [215, 83, 163, 171, 49, 3.94, 167, 289, 20, [[80, 88, 18], [274, 196, 16]]],
    [83, 216, 178, 169, 52, 4.46, 291, 147, 19, [[199, 269, 20], [114, 90, 14]]]
]

function level(index) {
    var p = levels[index]
    return { x: p[0], y: p[1], cx: p[2], cy: p[3], r: p[4], gm: p[5] * 1000000,
             gx: p[6], gy: p[7], gate: p[8], rocks: p[9] }
}

function launch(p, dx, dy) {
    var scale = -2.72 * Math.min(1, maxPull / Math.sqrt(dx * dx + dy * dy))
    return { x: p.x, y: p.y, vx: dx * scale, vy: dy * scale, ticks: 0,
             best: Infinity, result: "" }
}

// Kick-drift-kick (velocity Verlet) avoids spiralling in on near-circular orbits.
function step(p, b) {
    if (b.result) return
    var beforeX = b.x, beforeY = b.y
    var x = p.cx - b.x, y = p.cy - b.y
    var d2 = x * x + y * y
    var k = 0.5 * dt * p.gm / (d2 * Math.sqrt(d2))
    b.vx += k * x
    b.vy += k * y
    b.x += dt * b.vx
    b.y += dt * b.vy
    b.ticks++
    x = p.cx - b.x
    y = p.cy - b.y
    d2 = x * x + y * y
    if (d2 <= (p.r + 4) * (p.r + 4)) {
        b.result = "planet"
        return
    }
    k = 0.5 * dt * p.gm / (d2 * Math.sqrt(d2))
    b.vx += k * x
    b.vy += k * y
    for (var i = 0; i < p.rocks.length; i++) {
        var rock = p.rocks[i]
        x = b.x - rock[0]
        y = b.y - rock[1]
        if (x * x + y * y <= (rock[2] + 4) * (rock[2] + 4)) {
            b.result = "rock"
            return
        }
    }
    x = b.x - p.gx
    y = b.y - p.gy
    var offset = Math.sqrt(x * x + y * y)
    // Stop at closest approach inside the portal, so a bullseye looks different
    // from a graze and the score is based on the actual path.
    if (b.best <= p.gate && offset >= b.best) {
        // This step confirmed that the previous sample was the closest.
        // Show the position that actually earned the score.
        b.x = beforeX
        b.y = beforeY
        b.result = "hit"
        return
    }
    b.best = Math.min(b.best, offset)
    if (b.x < -5 || b.x > 349 || b.y < -5 || b.y > 349) b.result = "escape"
    if (b.ticks >= 440 && !b.result) b.result = b.best <= p.gate ? "hit" : "orbit"
}

function stars(p, b, attempts) {
    if (b.result !== "hit") return 0
    return 1 + (b.best <= p.gate * 0.55 ? 1 : 0) + (attempts <= 3 ? 1 : 0)
}

// Relative release points with enough margin for small touch deviations.
var hints = [[-2,92],[12,90],[-89,-7],[90,-40],[-29,76],[-23,82],[-53,-67],[-12,88]]

function forecast(p, dx, dy, ticks) {
    var b = launch(p, dx, dy)
    var path = []
    while (b.ticks < ticks && !b.result) {
        step(p, b)
        if (b.ticks % 6 === 0 || b.result)
            path.push({x:b.x, y:b.y, result:b.result})
    }
    return path
}
