// Planets are stored by solar order in Planets.js. The journey starts from Earth.
var order = [2, 3, 1, 0, 4, 5, 6, 7]
var activities = ["Orbit", "Gravity", "Stars"]
var tones = ["#54ebcb", "#ffb37f", "#b8a3ff"]
var blank = "000000000000000000000000"

function medals(scores, slot) {
    var digit = Number(scores.charAt(slot))
    return digit >= 1 && digit <= 3 ? digit : 0
}

function count(scores, first, length, wins) {
    var n = 0
    for (var i = 0; i < length; ++i) {
        var rating = medals(scores, first + i)
        n += wins ? (rating > 0 ? 1 : 0) : rating
    }
    return n
}

function reached(scores) {
    var stage = 0
    while (stage < 7 && count(scores, stage*3, 3, true) >= 2) ++stage
    return stage
}

function route(day) {
    // All players receive the same three stops on a given local calendar day.
    // Always include an introductory, intermediate and advanced mission.
    var n = Math.floor(Date.UTC(day.getFullYear(), day.getMonth(), day.getDate()) / 86400000)
    var stages = [n % 3, 3 + Math.floor(n / 2) % 3, 6 + Math.floor(n / 3) % 2]
    var offset = (n + Math.floor(n / 7)) % 3
    return stages.map(function(stage, i) {
        return { stage: stage, activity: (offset + i * (1 + n%2)) % 3 }
    })
}

function qualifies(scores) {
    return count(scores, 0, 3, true) === 3 && count(scores, 0, 3, false) >= 6
}

function complete(scores, slot, stars, daily, bonus) {
    var size = daily ? 3 : 24
    if (slot < 0 || slot >= size || Math.floor(slot) !== slot ||
        Math.floor(stars) !== stars || stars < 1 || stars > 3)
        throw new Error("Invalid mission result")
    var old = medals(scores, slot)
    var next = scores.slice(0, slot) + Math.max(old, stars) + scores.slice(slot+1)
    var improved = Math.max(0, stars - old)
    var prize = daily && !qualifies(scores) && qualifies(next)
    var opened = !daily && reached(next) > reached(scores)
    var cleared = !daily && count(scores, 0, 24, true) < 24 && count(next, 0, 24, true) === 24
    var perfect = !daily && scores !== next && count(next, 0, 24, false) === 72
    return {
        scores: next, stars: stars, improved: improved, prize: prize, opened: opened,
        cleared: cleared, perfect: perfect,
        coins: 3 + bonus * 2 + improved * 5 + (old ? 0 : 7) + (prize ? 60 : 0) +
               (cleared ? 100 : 0) + (perfect ? 200 : 0),
        xp: 5 + improved * 10 + (old ? 0 : 15) + (prize ? 50 : 0)
    }
}

// Complete a set before chasing better medals. On the last planet, offer
// earlier missing missions so a player can collect all 72 stars.
function suggest(scores, slot, daily) {
    var base = daily ? 0 : Math.floor(slot/3)*3
    for (var i = 1; i < 3; i++) {
        var candidate = base + (slot+i)%3
        if (!medals(scores, candidate)) return candidate
    }
    if (!daily && base < 21 && count(scores, base+3, 3, true) < 3)
        return base+3+scores.slice(base+3,base+6).indexOf("0")
    var lowest = 3, best = -1
    for (var j = 1; j <= scores.length; ++j) {
        var k = (slot+j) % scores.length
        if (medals(scores, k) < lowest) {
            lowest = medals(scores, k)
            best = k
        }
    }
    return best
}

// These are permanent equipment purchases. Toggling gear is always free.
var prices = [50, 35, 40]
function equip(index, wallet, owned, enabled) {
    var bit = 1 << index
    if (index < 0 || index >= prices.length || index !== Math.floor(index)) return null
    if (!(owned & bit)) {
        if (wallet < prices[index]) return null
        wallet -= prices[index]
        owned |= bit
    }
    return { coins: wallet, gear: owned, equipped: (enabled ^ bit) & owned }
}
