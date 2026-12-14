const fs = require("node:fs")
const vm = require("node:vm")
const assert = require("node:assert/strict")
const rules = {}
vm.runInNewContext(fs.readFileSync(__dirname + "/../app/qml/Rules.js", "utf8"), rules)

for (let i = 0; i < 5; i++) {
    const limit = rules.limits[i]
    for (const sign of [-1, 1]) {
        assert.ok(rules.result(1 + sign * limit / 100, i).won)
        assert.ok(!rules.result(1 + sign * (limit + 0.01) / 100, i).won)
    }
    assert.equal(rules.result(1, i).reward, 20)
    for (const [w, h] of [[360,640], [1080,2400], [720,1224], [1024,768]]) {
        const length = rules.radius(w,h,i) * 2 * Math.PI
        for (const start of [.28*h, .70*h, .90*h]) {
            assert.equal(rules.pull(start, start + 40, length), 0)
            assert.ok(rules.pull(start, 0, length) > 1.12)
            const release = start - Math.min(length, (start - 6) / 1.18)
            assert.ok(rules.result(rules.pull(start, release, length), i).won)
        }
    }
}
assert.equal(rules.result(0.8821, 0).percent, 88.21)
assert.equal(rules.result(0.8696, 0).close, false)
assert.ok(rules.result(0.9029, 0).close)
assert.equal(rules.result(1.0971, 0).accuracy, 90.29)
assert.equal(rules.result(1.15, 0).short, false)
console.log("Passed: five levels, timing-independent gestures, overshoot, scoring and boundaries")
