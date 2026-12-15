// The first two upgrades apply at the start of a run. The third boosts each win.
function start(upgrades) {
    var lives = 3 + upgrades[0]
    return {
        round: 1, planet: 2, lives: lives, maxLives: lives, shields: upgrades[1],
        combo: 0, streak: 0, multiplier: 1, points: 0, tolerance: 10, size: 1,
        added: 0, healed: false, protectedCombo: false, coins: 0, xp: 0
    }
}

// Never pass a partial checkpoint into step(): arithmetic on a missing
// round or counter would turn the next score and board dimensions into NaN.
function restore(checkpoint) {
    if (!checkpoint) return null
    var saved
    try { saved = JSON.parse(checkpoint) } catch (e) { return null }
    if (!saved) return null
    function integer(n, low, high) {
        return isFinite(n) && Math.floor(n) === n && n >= low && n <= high
    }
    if (!integer(saved.round, 1, 2147483647) || !integer(saved.planet, 0, 7) ||
        typeof saved.size !== "number" || !(saved.size >= 0.62 && saved.size <= 1.07) ||
        !integer(saved.tolerance, 1, 10) || !integer(saved.maxLives, 3, 6) ||
        !integer(saved.lives, 1, saved.maxLives) || !integer(saved.shields, 0, 3) ||
        !integer(saved.combo, 0, saved.round - 1) || !integer(saved.streak, 0, saved.combo) ||
        !integer(saved.multiplier, 1, 5) || !integer(saved.points, 0, 9007199254740991))
        return null
    return saved
}

// points is cumulative. added, coins and xp are the rewards for this turn only.
function step(run, accuracy, upgrades) {
    var won = run.lives > 0 && accuracy >= 100 - run.tolerance
    var perfect = won && accuracy >= 99.5
    var shield = !won && run.lives > 1 && run.combo > 0 && run.shields > 0
    var combo = won ? run.combo + 1 : shield ? run.combo : 0
    var multiplier = Math.min(5, 1 + Math.floor(combo / 3))

    // A shield saves the score multiplier, but a heal needs five clean hits.
    var streak = won ? run.streak + 1 : 0
    var healed = won && streak % 5 === 0 && run.lives < run.maxLives
    var lives = won ? run.lives + (healed ? 1 : 0) : Math.max(0, run.lives - 1)
    var added = won ? multiplier * (Math.round(accuracy) + 5 * (run.round - 1) +
                                    (perfect ? 50 : 0)) : 0
    var round = lives > 0 ? run.round + 1 : run.round

    // Strides 3 and 17 visit all eight planets and all 46 sizes, respectively.
    // Start at Earth (2) with a 100% scale. Keep the final board on game over.
    return {
        round: round,
        planet: (2 + 3 * (round - 1)) % 8,
        size: (62 + (38 + 17 * (round - 1)) % 46) / 100,
        tolerance: Math.max(1, 10 - Math.floor((round - 1) / 3)),
        lives: lives,
        maxLives: run.maxLives,
        shields: run.shields - (shield ? 1 : 0),
        combo: combo,
        streak: streak,
        multiplier: multiplier,
        points: run.points + added,
        added: added,
        healed: healed,
        protectedCombo: shield,
        coins: won ? 10 + upgrades[2] * 2 + (perfect ? 10 : 0) : 0,
        xp: won ? 20 + 2 * (10 - run.tolerance) + (perfect ? 10 : 0) : 0
    }
}

function rank(totalXP) {
    var current = isFinite(totalXP) ? Math.max(0, Math.floor(totalXP)) : 0
    var level = 1
    var needed = 100
    while (current >= needed) {
        current -= needed
        needed += 25
        level++
    }
    return { level: level, current: current, needed: needed }
}

// Upgrade level is the current tier, starting at zero. Tier three is complete.
var prices = [[50, 120, 240], [60, 130, 260], [40, 110, 220]]

function price(index, upgradeLevel) {
    return prices[index][upgradeLevel] || 0
}

function requiredRank(index, upgradeLevel) {
    return upgradeLevel >= 3 ? 0 : 1 + index + 3 * upgradeLevel
}
