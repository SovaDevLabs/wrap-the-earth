const fs = require("node:fs")
const vm = require("node:vm")
const assert = require("node:assert/strict")
const orbit = {}
vm.runInNewContext(fs.readFileSync(__dirname + "/../app/qml/Orbit.js", "utf8"), orbit)

function play(path, laneFor, shield = false) {
    let result = {lives: 3, collected: 0, shield}
    for (const [i, note] of path.events.entries()) {
        result = orbit.cross(note, laneFor(note, i), result.lives, result.collected, result.shield)
        if (result.lives === 0) break
    }
    return result
}

let previous = 0
for (let stage = 0; stage < 8; stage++) {
    const path = orbit.course(stage)
    const notes = path.events
    assert.ok(path.duration >= 15000 && path.duration <= 35000)
    assert.equal(notes[0].lane, 1)
    assert.ok(notes[0].at >= 1200)
    let switches = 1
    for (let i = 1; i < notes.length; i++) {
        const gap = notes[i].at - notes[i-1].at
        assert.ok(gap >= 750)
        assert.ok(gap * 2 * Math.PI / Math.abs(path.lap) > .75)
        if (notes[i].lane !== notes[i-1].lane) switches++
    }
    assert.ok(switches > previous)
    previous = switches
    for (const lane of [0, 1]) {
        assert.equal(play(path, () => lane).lives, 0)
        assert.equal(play(path, () => lane, true).lives, 0)
    }
    for (let misses = 0; misses <= 3; misses++) {
        const result = play(path, (note, i) => i < misses ? 1 - note.lane : note.lane)
        assert.equal(result.lives, 3 - misses)
        if (misses < 3)
            assert.equal(result.collected, notes.slice(misses).filter(note => note.crystal).length)
        if (!misses) assert.equal(result.collected, path.total)
    }
    for (let misses = 0; misses <= 4; misses++) {
        const result = play(path, (note, i) => i < misses ? 1 - note.lane : note.lane, true)
        assert.equal(result.shield, misses === 0)
        assert.equal(result.lives, Math.min(3, 4 - misses))
        if (misses < 4)
            assert.equal(result.collected, notes.slice(misses).filter(note => note.crystal).length)
    }
    for (const note of notes) {
        const block = orbit.cross(note, 1 - note.lane, 3, 0, true)
        assert.equal(block.absorbed, true)
        assert.equal(block.shield, false)
        assert.equal(block.collected, 0)
        const hit = orbit.cross(note, 1 - note.lane, block.lives, 0, block.shield)
        assert.equal(hit.absorbed, false)
        assert.equal(hit.lives, 2)
    }
    console.log("Orbit", stage + 1, path.duration / 1000, "s,", path.total, "crystals,", switches, "taps")
}
