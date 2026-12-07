.pragma library
// Clock solitaire rules. A card is {r, s}. 13 piles of 4 face-down cards. Pile 13 (the centre, Kings) is turned first.
// Each turned card goes face up onto the pile numbered by its rank (A=1 ... J=11, Q=12, K=13), and the next card
// to turn comes from that pile. The game is lost when the pile you must turn is empty; it is won when all 52 are turned.
function newGame(d) {                        // d: 52 shuffled {r, s}
    var piles = []
    for (var k = 0; k < 13; k++) {
        var down = []
        for (var m = 0; m < 4; m++) { var c = d[k * 4 + m]; down.push({ r: c.r, s: c.s }) }
        piles.push({ down: down, up: [] })
    }
    return { piles: piles, cur: 13, turned: 0, status: "play" }
}
function turn(g) {
    if (g.status !== "play") return g
    var n = JSON.parse(JSON.stringify(g))
    var p = n.piles[n.cur - 1]
    if (!p.down.length) { n.status = "lost"; return n }
    var c = p.down.pop()
    n.piles[c.r - 1].up.push(c)
    n.cur = c.r
    n.turned++
    if (n.turned === 52) n.status = "won"
    else if (!n.piles[n.cur - 1].down.length) n.status = "lost"
    return n
}
// "play" | "won" | "lost". The pile to turn from is empty only once the 4th king has shown up (the centre pile holds
// 4 cards and every king turned lands face up on it), so that ends the game unless all 52 cards are already turned.
function evaluate(g) {
    if (g.turned >= 52) return "won"
    var p = g.piles[g.cur - 1]
    return p && p.down.length === 0 ? "lost" : "play"
}
if (typeof module !== "undefined") module.exports = { newGame: newGame, turn: turn, evaluate: evaluate }
