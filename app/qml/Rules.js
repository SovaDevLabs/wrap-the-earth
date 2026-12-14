// The string starts at the left tangent. One turn consumes 2πr of string.
var sizes = [1, 0.81, 1.07, 0.70, 0.93]
var limits = [5, 4, 3, 2, 1]
var prices = [0, 15, 25, 35, 45, 60]
var colors = ["#191824", "#ea4364", "#2976e8", "#0a9980", "#954ed3", "#ef9416"]

function radius(width, height, level) {
    return Math.min(width * 0.156, height * 0.088) * sizes[level]
}

// Keep the gesture 1:1 when there is room. Even a high starting point
// should allow a full circle plus a little excess before the top edge.
function pull(start, current, circumference) {
    var reach = Math.min(circumference, Math.max(1, (start - 6) / 1.18))
    return Math.min(1.5, Math.max(0, (start - current) / reach))
}

function result(turns, level) {
    var percent = Math.round(turns * 10000) / 100
    var error = Math.abs(Math.round(turns * 10000) - 10000)
    var won = error <= 100 * limits[level]
    return {
        percent: percent,
        accuracy: Math.max(0, 10000 - error) / 100,
        short: percent < 100,
        close: error <= 1000,
        won: won,
        reward: won ? (error <= 50 ? 20 : 10) : 0
    }
}
