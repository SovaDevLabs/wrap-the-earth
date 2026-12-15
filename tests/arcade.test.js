const fs = require("node:fs")
const vm = require("node:vm")
const assert = require("node:assert/strict")
const arcade = {}
vm.runInNewContext(fs.readFileSync(__dirname + "/../app/qml/Arcade.js", "utf8"), arcade)

const base = Object.freeze([0, 0, 0])
const full = Object.freeze([3, 3, 3])
const first = Object.freeze(arcade.start(base))
assert.deepEqual({...first}, {
    round: 1, planet: 2, lives: 3, maxLives: 3, shields: 0,
    combo: 0, streak: 0, multiplier: 1, points: 0, tolerance: 10, size: 1,
    added: 0, healed: false, protectedCombo: false, coins: 0, xp: 0
})
const edge = arcade.step(first, 90, base)
assert.notEqual(edge, first)
assert.equal(edge.added, 90)
assert.equal(edge.points, 90)
assert.equal(edge.coins, 10)
assert.equal(edge.xp, 20)
assert.equal(arcade.step(first, 89.99, base).lives, 2)
const normal = arcade.step(first, 99.49, base)
const perfect = arcade.step(first, 99.5, base)
assert.ok(perfect.added > normal.added)
assert.equal(perfect.coins, 20)
assert.equal(perfect.xp, 30)
assert.equal(arcade.step(first, 100, full).coins, 26)

let run = first
const sizes = new Set()
const planets = new Set()
for (let i = 1; i <= 500; i++) {
    assert.equal(run.round, i)
    assert.equal(run.tolerance, Math.max(1, 10 - Math.floor((i - 1) / 3)))
    assert.ok(run.size >= .62 && run.size <= 1.07)
    assert.ok(Number.isInteger(run.planet) && run.planet >= 0 && run.planet <= 7)
    sizes.add(run.size)
    planets.add(run.planet)
    const miss = arcade.step(run, 100 - run.tolerance - .01, base)
    assert.equal(miss.combo, 0)
    assert.equal(miss.multiplier, 1)
    assert.equal(miss.points, run.points)
    assert.equal(miss.lives, 2)
    assert.deepEqual([miss.added, miss.coins, miss.xp], [0, 0, 0])
    const next = arcade.step(Object.freeze(run), 100 - run.tolerance, base)
    assert.equal(next.combo, i)
    assert.equal(next.multiplier, Math.min(5, 1 + Math.floor(i / 3)))
    assert.ok(next.added > run.added)
    assert.equal(next.points, run.points + next.added)
    assert.equal(next.lives, 3)
    assert.equal(next.healed, false)
    assert.notEqual(next.planet, run.planet)
    assert.notEqual(next.size, run.size)
    run = next
}
assert.equal(sizes.size, 46)
assert.equal(planets.size, 8)

run = arcade.start(full)
assert.equal(run.maxLives, 6)
run = arcade.step(run, 0, full)
assert.equal(run.shields, 3) // No combo to protect.
for (let i = 0; i < 4; i++) run = arcade.step(run, 100, full)
run = arcade.step(run, 0, full)
assert.equal(run.lives, 4)
assert.equal(run.shields, 2)
assert.equal(run.combo, 4)
assert.equal(run.multiplier, 2)
assert.equal(run.protectedCombo, true)
for (let i = 1; i <= 10; i++) {
    run = arcade.step(run, 100, full)
    assert.equal(run.protectedCombo, false)
    assert.equal(run.healed, i % 5 === 0)
    assert.equal(run.lives, 4 + Math.floor(i / 5))
}
for (let i = 0; i < 3; i++) run = arcade.step(run, 0, full)
assert.equal(run.shields, 0)
assert.equal(run.combo, 0)

run = first
for (let i = 0; i < 2; i++) run = arcade.step(run, 0, base)
const loss = arcade.step(run, 0, base)
assert.equal(loss.lives, 0)
assert.equal(loss.round, 3)
assert.equal(loss.planet, run.planet)
assert.equal(arcade.step(loss, 100, base).added, 0)

// Losing the last life ends the streak. A shield cannot save a combo
// when there is no next round to carry it into.
let last = arcade.start([0, 1, 0])
for (const accuracy of [0, 0, 100, 0]) last = arcade.step(last, accuracy, base)
assert.equal(last.lives, 0)
assert.equal(last.protectedCombo, false)
assert.equal(last.combo, 0)

assert.deepEqual(arcade.restore(JSON.stringify(edge)), edge)
assert.deepEqual(arcade.restore(JSON.stringify(run)), run)
for (const invalid of ["{", "null", "[]", JSON.stringify(loss),
                       JSON.stringify({lives: 2, planet: 2, size: 1}),
                       JSON.stringify({...edge, round: null}),
                       JSON.stringify({...edge, lives: 7}),
                       JSON.stringify({...edge, planet: 1.5}),
                       JSON.stringify({...edge, points: "150"})]) {
    assert.equal(arcade.restore(invalid), null)
}

let xp = 0
for (let level = 1; level <= 100; level++) {
    const needed = 100 + 25 * (level - 1)
    for (const current of [0, needed - 1]) {
        assert.deepEqual({...arcade.rank(xp + current)}, {level, current, needed})
    }
    xp += needed
}
for (let index = 0; index < 3; index++) {
    let last = 0
    for (let tier = 0; tier < 3; tier++) {
        assert.equal(arcade.requiredRank(index, tier), 1 + index + tier * 3)
        assert.ok(arcade.price(index, tier) > last)
        last = arcade.price(index, tier)
    }
    assert.equal(arcade.price(index, 3), 0)
    assert.equal(arcade.requiredRank(index, 3), 0)
}
console.log("Passed: arcade rounds, thresholds, rewards, combos, lives, ranks and upgrades")
