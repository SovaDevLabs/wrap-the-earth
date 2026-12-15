const assert = require("node:assert/strict")
const fs = require("node:fs")
const vm = require("node:vm")
const j = {}
vm.runInNewContext(fs.readFileSync(__dirname + "/../app/qml/Journey.js", "utf8"), j)
let scores = j.blank
assert.equal(j.reached(scores),0)
for (let p = 0; p < 8; p++) {
    for (let k of [1,0]) {
        const result = j.complete(scores,p*3+k,2,false,0)
        scores = result.scores
        assert.equal(result.opened, p < 7 && k === 0)
        assert.equal(j.reached(scores),Math.min(7,p + (k === 0 ? 1 : 0)))
        assert.equal(j.suggest(scores,p*3+k,false), p*3 + 2)
    }
}
for (let i=0; i<24; i++) {
    const result = j.complete(scores,i,3,false,0)
    scores = result.scores
    assert.equal(result.cleared,i===23)
    assert.equal(result.perfect,i===23)
}
assert.equal(j.suggest(scores,23,false),-1)
const replay = j.complete(scores,23,1,false,2)
assert.equal(replay.scores,scores)
assert.ok(!replay.perfect && !replay.cleared && !replay.improved)
assert.equal(replay.coins,7)
assert.equal(j.suggest("333"+j.blank.slice(3),2,false),3)
assert.equal(j.suggest("333330"+j.blank.slice(6),0,false),5)
assert.equal(j.suggest("231",1,true),2)
assert.ok(!j.qualifies("330"))
assert.ok(!j.qualifies("221"))
assert.ok(j.complete("221",2,2,true,0).prize)
assert.ok(!j.complete("222",2,3,true,0).prize)
assert.ok(j.complete("330",2,1,true,0).prize)
assert.throws(()=>j.complete("000",3,1,true,0))
for(let day=1;day<=730;day++){
    const date=new Date(2026,0,day)
    const route=j.route(date)
    assert.equal(new Set(route.map(r=>r.activity)).size,3)
    assert.ok(route[0].stage<3 && route[1].stage>=3 && route[2].stage>=6 && route[2].stage<=7)
    assert.equal(JSON.stringify(route), JSON.stringify(j.route(new Date(2026,0,day,23,59))))
    assert.notEqual(JSON.stringify(route), JSON.stringify(j.route(new Date(2026,0,day+1))))
}
console.log("Passed expedition progression, star records, one-time rewards and two years of daily routes")
let wallet = 125, gear = 0, equipped = 0
for (const index of [1, 0, 2]) {
    const bit = 1 << index
    assert.equal(j.equip(index, j.prices[index]-1, gear, equipped), null)
    for (const active of [true,false,true]) {
        const purchase=j.equip(index,wallet,gear,equipped)
        assert.equal(purchase.coins, wallet - (gear & bit ? 0 : j.prices[index]))
        assert.equal(!!(purchase.equipped & bit),active)
        wallet=purchase.coins
        gear=purchase.gear
        equipped=purchase.equipped
    }
}
assert.deepEqual([wallet, gear, equipped],[0,7,7])
console.log("Passed module purchases, balance checks and free activation")
