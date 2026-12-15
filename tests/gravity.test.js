const fs = require("node:fs")
const vm = require("node:vm")
const assert = require("node:assert/strict")
const gravity = { Math }
vm.runInNewContext(fs.readFileSync(__dirname + "/../app/qml/Gravity.js", "utf8"), gravity)

function shoot(p, dx, dy) {
    const b = gravity.launch(p, dx, dy)
    while (!b.result && b.ticks < 500) gravity.step(p, b)
    assert.ok(b.result)
    return b
}

assert.equal(gravity.levels.length, 8)
const totals = []
const outcomes = new Set()
for (let index = 0; index < 8; index++) {
    const p = Object.freeze(gravity.level(index))
    const [dx, dy] = gravity.hints[index]
    const b = shoot(p, dx, dy)
    assert.equal(b.result, "hit")
    assert.equal(gravity.stars(p, b, 1), 3)
    assert.equal(gravity.stars(p, b, 4), 2)
    assert.equal(gravity.stars(p, {result: "hit", best: p.gate - 1}, 5), 1)
    assert.equal(gravity.stars(p, {result: "planet", best: 0}, 1), 0)
    // Every hint must work even with a few pixels of touch jitter.
    for (let x = -3; x <= 3; x++) {
        for (let y = -3; y <= 3; y++) {
            if (x*x + y*y > 9) continue
            assert.equal(shoot(p, dx + x, dy + y).result, "hit", "stage " + index)
        }
    }
    const last = gravity.forecast(p, dx, dy, 500).at(-1)
    assert.deepEqual([last.x, last.y, last.result], [b.x, b.y, b.result])
    assert.equal(shoot(p, 0, 0).result, "planet")
    // Sweep the possible gestures, excluding positions close to screen edges.
    // The puzzle must accept a range of powers and directions.
    let wins = 0, weakest = Infinity, strongest = 0
    for (let x = -104; x <= 104; x += 4) {
        for (let y = -104; y <= 104; y += 4) {
            const length = Math.hypot(x, y)
            if (length > gravity.maxPull || length < 10) continue
            if (p.x + x < 10 || p.x + x > 334 || p.y + y < 10 || p.y + y > 334) continue
            const shot = shoot(p, x, y)
            const result = shot.result
            outcomes.add(result)
            if (result !== "hit") continue
            const distance = Math.hypot(shot.x - p.gx, shot.y - p.gy)
            assert.ok(Math.abs(distance - shot.best) < 1e-8, "visible probe matches score")
            wins++
            weakest = Math.min(weakest, length)
            strongest = Math.max(strongest, length)
        }
    }
    assert.ok(wins >= 28 && strongest - weakest > 10, "stage " + index)
    totals.push(wins)
}
assert.deepEqual(outcomes, new Set(["hit", "planet", "rock", "escape", "orbit"]))
console.log("Passed: gravity, forecasts, stars and jitter. Winning pulls by stage (4 px grid):", totals.join(", "))
