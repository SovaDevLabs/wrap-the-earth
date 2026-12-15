const fs = require("node:fs")
const vm = require("node:vm")
const assert = require("node:assert/strict")
const sky = {}
vm.runInNewContext(fs.readFileSync(__dirname + "/../app/qml/Stars.js", "utf8"), sky)

// Replay each recommended step, including after an arbitrary legal detour.
let links = 0, branches = 0, recovered = 0
for (let stage = 0; stage < 8; ++stage) {
    const map = sky.chart(stage)
    const points = map.points
    const n = map.edges.length
    links += n
    assert.equal(n, [6,8,8,10,10,15,15,27][stage])
    map.edges.forEach(([a,b], id) => {
        assert.notEqual(a,b)
        assert.equal(sky.edgeId(map,b,a),id)
        // No other star can silently intercept a straight swipe.
        const hit = sky.hits(map,...points[a],...points[b],18)
        assert.deepEqual(Array.from(hit,h => h.i),[a,b])
        assert.equal(sky.allowed(map,[a,b],a),false)
    })
    for (const [x,y] of points) {
        assert.ok(x >= 24 && x <= 320 && y >= 24 && y <= 320)
        assert.equal(sky.hits(map,x,y,x,y,24).length,1)
    }
    const route = []
    for (let k = 0; k <= n; ++k) {
        const h = sky.hint(map, route)
        assert.equal(h.path.length,k)
        assert.ok(sky.allowed(map,route,h.next))
        for (let i = 0; i < points.length; ++i) {
            if (!sky.allowed(map,route,i)) continue
            const path = Object.freeze([...route,i])
            ++branches
            if (sky.canFinish(map,path)) continue
            ++recovered
            const rescue = sky.hint(map,path)
            assert.deepEqual([...rescue.path],route)
            assert.ok(sky.allowed(map,route,rescue.next))
            assert.ok(sky.canFinish(map,[...route,rescue.next]))
        }
        route.push(h.next)
    }
    assert.equal(sky.hint(map,route).next,-1)
    assert.equal(new Set(sky.drawn(map,route)).size,n)
    assert.ok(!sky.drawn(map,route).includes(-1))
}

// A premature crossing to the second wing of the butterfly leaves two
// complete loops behind. Repair it even after several more valid moves.
const butterfly = sky.chart(5)
const stranded = [3,0,1,2,3,6,7,8,9,6]
const recovery = sky.hint(butterfly,stranded)
assert.deepEqual([...recovery.path],[3,0,1,2,3])
assert.ok([4,5].includes(recovery.next))
assert.equal(sky.reward(false,false),3)
assert.equal(sky.reward(true,false),2)
assert.equal(sky.reward(false,true),1)
assert.equal(sky.reward(true,true),1)
console.log("Constellations passed: 8 charts, " + links + " links, " +
    branches + " alternatives, " + recovered + " recoveries")

// Independent oracle: explore every reachable trail from every playable
// origin, caching equivalent states by their endpoint and remaining links.
let states = 0, hazards = 0
for (let stage = 0; stage < 8; ++stage) {
    const map = sky.chart(stage)
    const memo = new Map()
    const full = (1 << map.edges.length) - 1
    assert.deepEqual([...sky.scan(map, []).edges], [])
    function explore(path, remaining) {
        const head = path[path.length-1]
        const key = remaining * map.points.length + head
        if (memo.has(key)) return memo.get(key)
        let choices = 0
        const bad = []
        map.edges.forEach(([a,b], id) => {
            if (!(remaining & (1 << id)) || (a !== head && b !== head)) return
            ++choices
            if (!explore([...path, a === head ? b : a], remaining ^ (1 << id))) bad.push(id)
        })
        const scan = sky.scan(map,path)
        assert.deepEqual([...scan.edges], bad)
        assert.equal(scan.stranded, choices > 0 && choices === bad.length)
        hazards += bad.length
        ++states
        const solved = remaining === 0 || choices > bad.length
        memo.set(key,solved)
        return solved
    }
    map.points.forEach((point,i) => {
        if (sky.canFinish(map,[i])) assert.ok(explore([i],full))
    })
}
console.log("Scanner passed: " + states + " positions, " + hazards + " hazards")
