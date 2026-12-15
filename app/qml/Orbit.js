// O / I: crystal on the outer / inner orbit. + / -: clear outer / inner
// orbit with a rock on the other one. A space adds a half-beat of rest.
// Negative lap times fly counterclockwise.
var routes = [
    [8400, 1490, "OOII OII OOI"],
    [7750, 1360, "O+II OIO I-OIO"],
    [-7440, 1240, "OIOI O+OI IO-I OI"],
    [7150, 1140, "OO-I+I OI+IOI OIIO"],
    [-6700, 1030, "O+OIOI O-IOI+ I-OIO OI"],
    [6400, 950, "OIOIO+ I-OIOI OI+O-I IOIOI"],
    [5930, 860, "O+I-OI OI+I-OI OIOI-O I+IOIO IOI"],
    [-5490, 780, "OI-OI+OI OIO+I-OI O+I-OIOI OIOI+OIO I-OIOI"]
]

function course(stage) {
    var route = routes[stage]
    var notes = []
    var time = 1450
    var total = 0
    for (var i = 0; i < route[2].length; i++) {
        var c = route[2].charAt(i)
        if (c === " ") {
            time += route[1] / 2
            continue
        }
        var crystal = c === "O" || c === "I"
        if (crystal) total++
        notes.push({
            at: time, angle: Math.PI + time * 2 * Math.PI / route[0],
            lane: c === "O" || c === "+" ? 1 : 0, crystal: crystal
        })
        time += route[1]
    }
    return {
        events: notes, total: total, lap: route[0],
        duration: notes[notes.length - 1].at + 440
    }
}

// A shield absorbs the collision without collecting the missed crystal.
// Remaining lives are also the final star rating.
function cross(event, lane, lives, collected, shield) {
    var hit = lane !== event.lane
    return {
        lives: hit && !shield ? lives - 1 : lives,
        shield: !!shield && !hit,
        absorbed: !!shield && hit,
        collected: collected + (event.crystal && !hit ? 1 : 0)
    }
}
