// Each polyline describes links in the sky, independent of the player's route.
// A crossing only joins two links if it has a star.
function chart(stage) {
    var points, lines
    switch (stage) {
    case 0: // Kite
        points = [[172,38],[288,139],[172,224],[56,139],[172,307]]
        lines = [[4,2,0],[0,1,2,3,0]]
        break
    case 1: // Infinity
        points = [[31,172],[99,68],[172,172],[245,68],[313,172],[245,276],[99,276]]
        lines = [[0,1,2,6,0],[2,3,4,5,2]]
        break
    case 2: // Observatory
        points = [[59,288],[285,288],[285,115],[172,34],[59,115]]
        lines = [[0,1,2,3,4,0],[0,2,4,1]]
        break
    case 3: // Compass
        points = [[172,35],[241,145],[310,255],[172,255],[34,255],[103,145],[172,318]]
        lines = [[0,1,2,3,4,5,0],[5,1,3,5],[6,3]]
        break
    case 4: // Pentacle
        points = [[172,29],[310,135],[258,293],[86,293],[34,135]]
        lines = [[0,1,2,3,4,0],[0,2,4,1,3,0]]
        break
    case 5: // Butterfly
        points = [[29,136],[77,40],[138,96],[99,178],[35,257],[127,306],
                  [245,178],[206,96],[267,40],[315,136],[309,257],[217,306]]
        lines = [[3,0,1,2,3],[3,4,5,3],[3,6],[6,7,8,9,6],[6,10,11,6]]
        break
    case 6: // Pinwheel
        points = [[51,51],[172,51],[293,51],[51,172],[172,172],[293,172],
                  [51,293],[172,293],[293,293]]
        lines = [[0,1,2,5,8,7,6,3,0],[1,4,7],[3,4,5],[1,3,7,5]]
        break
    default: // The vault
        points = []
        lines = [[1,4],[2,7],[8,13],[11,14],[0,1],[2,3]]
        for (var i = 0; i < 16; ++i)
            points.push([37 + 90 * (i % 4), 37 + 90 * Math.floor(i / 4)])
        for (var j = 0; j < 4; ++j) {
            lines.push([j,j+4,j+8,j+12])
            if (j) lines.push([4*j,4*j+1,4*j+2,4*j+3])
        }
    }
    var edges = []
    for (var l = 0; l < lines.length; ++l)
        for (var k = 1; k < lines[l].length; ++k)
            edges.push([lines[l][k-1], lines[l][k]])
    return { points: points, edges: edges }
}

function edgeId(map, a, b) {
    for (var i = 0; i < map.edges.length; ++i) {
        var e = map.edges[i]
        if ((a === e[0] && b === e[1]) || (a === e[1] && b === e[0])) return i
    }
    return -1
}

function drawn(map, path) {
    var ids = []
    for (var i = 1; i < path.length; ++i)
        ids.push(edgeId(map, path[i-1], path[i]))
    return ids
}

function allowed(map, path, next) {
    if (next < 0 || next >= map.points.length) return false
    if (!path.length) return true
    var id = edgeId(map, path[path.length-1], next)
    return id >= 0 && drawn(map, path).indexOf(id) === -1
}

// Euler's criterion on the remaining graph. A legal step may isolate
// untraced links, even when the last star still has neighbours.
function canFinish(map, path) {
    if (!path.length || path.length === map.edges.length + 1) return true
    var used = drawn(map, path)
    var graph = []
    var i
    for (i = 0; i < map.points.length; ++i) graph.push([])
    for (i = 0; i < map.edges.length; ++i) {
        if (used.indexOf(i) !== -1) continue
        var e = map.edges[i]
        graph[e[0]].push(e[1])
        graph[e[1]].push(e[0])
    }
    var start = path[path.length-1]
    var seen = [], queue = [start]
    while (queue.length) {
        var v = queue.pop()
        if (seen[v]) continue
        seen[v] = true
        for (i = 0; i < graph[v].length; ++i) queue.push(graph[v][i])
    }
    var odd = 0
    for (i = 0; i < graph.length; ++i) {
        if (graph[i].length && !seen[i]) return false
        odd += graph[i].length % 2
    }
    return odd === 0 || (odd === 2 && graph[start].length % 2 === 1)
}

// Check each available edge without selecting a route. A closed loop left
// behind by a bridge matters just as much as an immediate dead end.
function scan(map, path) {
    var risks = [], choices = 0
    if (path.length && path.length <= map.edges.length) {
        var head = path[path.length-1]
        var used = drawn(map, path)
        for (var k = 0; k < map.edges.length; ++k) {
            var e = map.edges[k]
            if ((e[0] !== head && e[1] !== head) || used.indexOf(k) >= 0) continue
            ++choices
            var next = e[0] === head ? e[1] : e[0]
            if (!canFinish(map, path.concat([next]))) risks.push(k)
        }
    }
    return { edges: risks, stranded: choices > 0 && risks.length === choices }
}

// Keep the longest recoverable prefix and suggest one safe step.
function hint(map, path) {
    var prefix = path.slice()
    while (!canFinish(map, prefix)) prefix.pop()
    for (var i = 0; i < map.points.length; ++i)
        if (allowed(map, prefix, i) && canFinish(map, prefix.concat([i])))
            return { path: prefix, next: i }
    return { path: prefix, next: -1 }
}

// Swept hit testing keeps fast swipes reliable between touch samples.
function hits(map, x, y, tx, ty, radius) {
    var dx = tx-x, dy = ty-y
    var length2 = dx*dx + dy*dy
    var result = []
    for (var i = 0; i < map.points.length; ++i) {
        var px = map.points[i][0]-x, py = map.points[i][1]-y
        var t = length2 ? Math.max(0, Math.min(1, (px*dx + py*dy)/length2)) : 0
        var d = (px-t*dx)*(px-t*dx) + (py-t*dy)*(py-t*dy)
        if (d <= radius*radius) result.push({ i: i, t: t, d: d })
    }
    result.sort(function(a,b) { return a.t-b.t || a.d-b.d })
    return result
}

function reward(mistake, helped) {
    return helped ? 1 : mistake ? 2 : 3
}
