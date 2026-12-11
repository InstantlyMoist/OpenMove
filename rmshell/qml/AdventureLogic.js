.pragma library
// Parsing and rules helpers for the Adventure app.
// t: "Press on carefully"
// t: "Search the area"
// t: "Rest and listen"
var FALLBACK = ["Press on carefully", "Search the area", "Rest and listen"]

function clean(s) { return (s || "").replace(/\*\*|__|`/g, "").replace(/\s+/g, " ").trim() }

function trimWords(t, n) {
    var w = t.split(/\s+/)
    if (w.length <= n) return t
    var cut = w.slice(0, n).join(" ")
    var m = cut.match(/^[\s\S]*[.!?]/)
    return m && m[0].length > cut.length * 0.4 ? m[0] : cut + "…"
}

// text -> { story, choices[3] }  never throws, always yields 3 choices
function parseTurn(text) {
    text = String(text || "").replace(/\r/g, "")
    var lines = text.split("\n"), story = [], choices = [], seen = false
    for (var i = 0; i < lines.length; i++) {
        var m = lines[i].match(/^\s*(?:\*\*)?\(?([1-9])[.):\]]\s*(.+)$/)
        if (m) { seen = true; var c = clean(m[2]); if (c) choices.push(trimWords(c, 9).replace(/[.…]+$/, "")) }
        else if (!seen) story.push(lines[i])
    }
    // inline "1. a 2. b 3. c" on a single line
    if (choices.length < 2) {
        var inl = text.match(/\b1[.)]\s*([\s\S]*?)\s*\b2[.)]\s*([\s\S]*?)(?:\s*\b3[.)]\s*([\s\S]*))?$/)
        if (inl) {
            choices = [inl[1], inl[2], inl[3]].filter(function(x) { return x }).map(function(x) { return trimWords(clean(x), 9).replace(/[.…]+$/, "") })
            story = [text.slice(0, text.search(/\b1[.)]\s/))]
        }
    }
    var s = clean(story.join(" ").replace(/choices?:?\s*$/i, "").replace(/what do you do\??\s*$/i, ""))
    s = trimWords(s, 80)
    choices = choices.filter(function(c) { return c.length > 1 }).slice(0, 3)
    for (var k = 0; choices.length < 3 && k < FALLBACK.length; k++) if (choices.indexOf(FALLBACK[k]) < 0) choices.push(FALLBACK[k])
    if (!s) s = "The dark passage stretches on. Something stirs ahead."
    return { story: s, choices: choices }
}

// t: "Healing herb"
// t: "Lucky charm"
// t: "Brass compass"
// t: "Silver key"
// t: "Oil flask"
var FINDS = ["Healing herb", "Lucky charm", "Brass compass", "Silver key", "Oil flask"]

// deterministic event from a random roll r in [0,1) ; returns {kind, text, dmg, item}
function rollEvent(r, r2, depth) {
    if (depth >= 9) return { kind: "goal", text: "You find the Moon Lantern glowing on a stone altar and take it. You win.", dmg: 0, item: "" }
    if (r < 0.28) { var d = 1 + Math.floor(r2 * 3); return { kind: "hurt", text: "Something hurts you for " + d + " damage.", dmg: d, item: "" } }
    if (r < 0.55) { var it = FINDS[Math.floor(r2 * FINDS.length) % FINDS.length]; return { kind: "item", text: "You find a " + it.toLowerCase() + ".", dmg: 0, item: it } }
    return { kind: "none", text: "Nothing special happens, but you move deeper.", dmg: 0, item: "" }
}

// apply event to state s = {hp,depth,inv[],log}; returns new state (charm absorbs a hit; inventory max 6)
function applyEvent(s, ev) {
    var n = { hp: s.hp, depth: s.depth + 1, inv: s.inv.slice(), note: "" }
    if (ev.kind === "hurt") {
        var ci = n.inv.indexOf("Lucky charm")
        // t: "Your lucky charm shatters and absorbs the blow."
        // t: "Your pack is full; you leave it."
        if (ci >= 0) { n.inv.splice(ci, 1); n.note = "Your lucky charm shatters and absorbs the blow." }
        else n.hp = Math.max(0, n.hp - ev.dmg)
    } else if (ev.kind === "item") {
        if (n.inv.length < 6) n.inv.push(ev.item); else n.note = "Your pack is full; you leave it."
    }
    return n
}

function useItem(s, name) {
    var n = { hp: s.hp, depth: s.depth, inv: s.inv.slice() }
    var i = n.inv.indexOf(name); if (i < 0) return null
    if (name === "Healing herb") { n.hp = Math.min(10, n.hp + 4); n.inv.splice(i, 1); return n }
    if (name === "Brass compass") { n.depth = Math.min(9, n.depth + 1); n.inv.splice(i, 1); return n }
    return null
}
