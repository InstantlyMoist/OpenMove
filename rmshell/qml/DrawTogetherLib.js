.pragma library
// Draw Together: pure helpers for the drawing modes over LanLink. No Qt or root references.
// Strokes are lists of points in 0..1 coordinates of the pad, so every tablet draws them at its own size.

var WORDS = {
    easy: ["apple", "house", "tree", "sun", "fish", "cat", "dog", "car", "boat", "hat", "bird", "cloud", "star", "moon",
           "flower", "cup", "ball", "kite", "door", "chair", "banana", "carrot", "snail", "rainbow", "pizza", "bicycle",
           "umbrella", "candle", "heart", "smile", "lamp", "ladder", "sock", "shoe", "egg", "pear", "crab", "owl", "frog", "bell"],
    hard: ["lighthouse", "hammock", "telescope", "compass", "volcano", "kangaroo", "windmill", "submarine", "snowflake",
           "dinosaur", "parachute", "waterfall", "hedgehog", "accordion", "skyscraper", "treasure", "tornado", "lantern",
           "bagpipes", "chandelier", "rollercoaster", "mermaid", "pyramid", "saxophone", "octopus", "trombone",
           "gingerbread", "hourglass", "jellyfish", "juggler", "kaleidoscope", "magnifier", "obelisk", "periscope",
           "scarecrow", "stethoscope", "tadpole", "wheelbarrow", "xylophone", "yoghurt"]
};

// Random word from the level's list, avoiding the ones already used this game (if the list allows).
function randomWord(level, used) {
    var list = WORDS[level] || WORDS.easy
    var left = list.filter(function (w) { return (used || []).indexOf(w) < 0 })
    var pool = left.length ? left : list
    return pool[Math.floor(Math.random() * pool.length)]
}

// Case, spaces and punctuation do not count when checking a guess.
function norm(s) {
    return String(s || "").toLowerCase().replace(/[^a-z0-9]+/g, " ").trim()
}

function matches(guess, word) {
    var g = norm(guess)
    return g.length > 0 && g === norm(word)
}

// "_ _ _ _ _" for a word the guessers still have to find.
function blanks(word) {
    var out = []
    for (var i = 0; i < String(word || "").length; i++) out.push(word[i] === " " ? "/" : "_")
    return out.join(" ")
}

// Points for a correct guess: quicker is better, 10 at the bell, up to 70 with the whole minute left.
function guessPoints(secsLeft) {
    var s = Math.max(0, Math.min(60, Math.round(secsLeft || 0)))
    return 10 + s
}
var DRAWER_POINTS = 5                                  // the drawer earns this per correct guesser

// Stroke lists -------------------------------------------------------------

// Keep only well-formed points from the network, clamped to the pad.
function cleanStroke(s) {
    if (!s || typeof s !== "object" || !s.id || !Array.isArray(s.pts)) return null
    var pts = []
    for (var i = 0; i < s.pts.length && pts.length < 4000; i++) {
        var p = s.pts[i]
        if (!Array.isArray(p) || typeof p[0] !== "number" || typeof p[1] !== "number") continue
        pts.push([Math.min(1, Math.max(0, p[0])), Math.min(1, Math.max(0, p[1]))])
    }
    if (!pts.length) return null
    return { id: String(s.id).slice(0, 80), by: String(s.by || "").slice(0, 80), col: String(s.col || "#000000").slice(0, 16), pts: pts }
}

// Adding the same stroke twice (the sender hears its own stroke back) changes nothing.
function addStroke(list, s) {
    var c = cleanStroke(s)
    if (!c) return list
    for (var i = 0; i < list.length; i++) if (list[i].id === c.id) return list
    return list.concat([c])
}

function removeStroke(list, id) {
    return list.filter(function (s) { return s.id !== id })
}

function removeBy(list, by) {
    return list.filter(function (s) { return s.by !== by })
}

// Apply a shared drawing message: { t: "stroke", s }, { t: "undo", id } or { t: "wipe", by }.
// For undo and wipe the sender may only remove its own strokes, so a client cannot erase someone else's.
function applyShared(list, m, from) {
    if (!m) return list
    if (m.t === "stroke") {
        if (m.s && from !== undefined && m.s.by !== from && from !== "host") return list
        return addStroke(list, m.s)
    }
    if (m.t === "undo") {
        var hit = list.filter(function (s) { return s.id === m.id })[0]
        if (!hit || (from !== undefined && from !== "host" && hit.by !== from)) return list
        return removeStroke(list, m.id)
    }
    if (m.t === "wipe") {
        if (from !== undefined && from !== "host" && m.by !== from) return list
        return removeBy(list, m.by)
    }
    return list
}

// Telephone drawing ---------------------------------------------------------

// Each player takes a turn on the chain that started with the player `step` places to their left.
// Step 0 writes a sentence, step 1 draws it, step 2 writes what the drawing shows, and so on.
function chainFor(p, step, n) {
    return (((p - step) % n) + n) % n
}

function kindAt(step) {
    return step % 2 === 0 ? "text" : "draw"
}

// Pages to read the finished chains one entry at a time: chain by chain, start to finish.
function revealPages(chains) {
    var pages = []
    for (var c = 0; c < chains.length; c++) {
        var e = chains[c].e || []
        for (var s = 0; s < e.length; s++) {
            if (e[s]) pages.push({ chain: c, step: s, owner: chains[c].owner, entry: e[s], of: e.length })
        }
    }
    return pages
}

// Players who have not yet sent in their part for the current step.
function missing(players, submitted) {
    return players.filter(function (id) { return !submitted[id] })
}

// Inbox -------------------------------------------------------------------

// Newest first, at most `max` notes.
function inboxAdd(inbox, note, max) {
    var out = [note].concat(inbox || [])
    return out.slice(0, max || 20)
}

// Number of pages for a paged list of `count` items, `per` per page (at least one page).
function pageCount(count, per) {
    return Math.max(1, Math.ceil(count / Math.max(1, per)))
}

if (typeof module !== "undefined") module.exports = {
    WORDS: WORDS, randomWord: randomWord, norm: norm, matches: matches, blanks: blanks, guessPoints: guessPoints,
    DRAWER_POINTS: DRAWER_POINTS, cleanStroke: cleanStroke, addStroke: addStroke, removeStroke: removeStroke,
    removeBy: removeBy, applyShared: applyShared, chainFor: chainFor, kindAt: kindAt, revealPages: revealPages,
    missing: missing, inboxAdd: inboxAdd, pageCount: pageCount
}
