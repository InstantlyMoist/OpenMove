.pragma library
// Tablet Link logic (no Qt here): folders for each kind of file, file chunking, message routing through the
// host, the shared scoreboard and turn timer, and presenter slides.
//
// Messages are envelopes {v: 1, from, to, k, p}. A tablet sends to "host" (the host decides), to "all" (every
// tablet) or to one tablet id. The host routes what it receives and adds nothing else.

var CHUNK = 262144                       // bytes per file piece (base64 on the wire)
var WARN_BYTES = 200 * 1024 * 1024       // above this the sender is warned it will take a long time
var MIN_FREE = 64 * 1024 * 1024          // keep this much free space when receiving

var CATS = [
    // t: "Game Boy games"  // t: "Music"  // t: "Pictures"  // t: "Books"  // t: "Comics"  // t: "Slides for presenter mode"
    { id: "games", label: "Game Boy games", rel: "gb/roms", exts: ["gb", "gbc"] },
    { id: "music", label: "Music", rel: "music", exts: ["mp3", "ogg", "m4a", "flac", "wav", "opus"] },
    { id: "pictures", label: "Pictures", rel: "pictures", exts: ["jpg", "jpeg", "png"] },
    { id: "books", label: "Books", rel: "books", exts: ["epub", "txt", "pdf"] },
    { id: "comics", label: "Comics", rel: "comics", exts: ["cbz", "cbr"] },
    { id: "slides", label: "Slides for presenter mode", rel: "slides", exts: ["png", "jpg", "jpeg"] }
]

function category(id) {
    for (var i = 0; i < CATS.length; i++) if (CATS[i].id === id) return CATS[i]
    return null
}

function extOf(name) {
    var s = String(name || "")
    var i = s.lastIndexOf(".")
    return i < 0 ? "" : s.slice(i + 1).toLowerCase()
}

// Which kind of file a name is (used to match the sender's list); null if none fits.
function categoryForFile(name) {
    var e = extOf(name)
    for (var i = 0; i < CATS.length; i++) if (CATS[i].exts.indexOf(e) >= 0) return CATS[i]
    return null
}

// File-name patterns for listing a category's folder (lower and upper case).
function listPatterns(cat) {
    var out = []
    for (var i = 0; i < cat.exts.length; i++) {
        out.push("*." + cat.exts[i])
        out.push("*." + cat.exts[i].toUpperCase())
    }
    return out
}

// Folder (relative to the launcher's data folder) where a received file of this kind is saved.
function destRel(catId) {
    var c = category(catId)
    return c ? c.rel : "received"
}

// A file name that is safe to create: no folders, no leading dots, never empty.
function safeName(name) {
    var s = String(name || "").replace(/[\/\\\u0000-\u001f]/g, "_").replace(/^\.+/, "").trim()
    return s || "file"
}

// "name.ext" -> "name (2).ext", "name (3).ext", ... until exists(candidate) is false.
function uniqueName(name, exists) {
    var base = safeName(name)
    if (!exists(base)) return base
    var dot = base.lastIndexOf(".")
    var stem = dot > 0 ? base.slice(0, dot) : base
    var ext = dot > 0 ? base.slice(dot) : ""
    for (var n = 2; n < 10000; n++) {
        var cand = stem + " (" + n + ")" + ext
        if (!exists(cand)) return cand
    }
    return base + "-" + Date.now()
}

function formatSize(bytes) {
    var b = Math.max(0, Number(bytes) || 0)
    if (b < 1024) return Math.round(b) + " bytes"
    if (b < 1024 * 1024) return Math.round(b / 1024) + " KB"
    if (b < 1024 * 1024 * 1024) return (b / (1024 * 1024)).toFixed(1) + " MB"
    return (b / (1024 * 1024 * 1024)).toFixed(2) + " GB"
}

function sizeWarning(bytes) {
    if (!(bytes > WARN_BYTES)) return ""
    return "This file is big (" + formatSize(bytes) + "). It can take many minutes over Wi-Fi."   // t: "This file is big (%1). It can take many minutes over Wi-Fi."
}

function chunkCount(size) {
    return Math.ceil(Math.max(0, Number(size) || 0) / CHUNK)
}

function chunkOffset(i) {
    return i * CHUNK
}

function percent(doneBytes, size) {
    if (!(size > 0)) return 100
    return Math.max(0, Math.min(100, Math.floor(doneBytes * 100 / size)))
}

// Routing. The host gets an envelope from `from` and says whether to handle it here and which tablets to pass it on to.
function routeAtHost(env, from, hostId, peerIds) {
    var to = env.to
    if (to === hostId || to === "host") return { local: true, forward: [] }
    if (to === "all") {
        var others = []
        for (var i = 0; i < peerIds.length; i++) if (peerIds[i] !== from) others.push(peerIds[i])
        return { local: true, forward: others }
    }
    if (peerIds.indexOf(to) >= 0 && to !== from) return { local: false, forward: [to] }
    return { local: false, forward: [] }
}

// A tablet that is not the host only handles what is for it (or for everyone).
function forTablet(env, myId) {
    return env.to === myId || env.to === "all"
}

function envelope(from, to, k, p) {
    return { v: 1, from: from, to: to, k: k, p: p === undefined ? {} : p }
}

// ── Scoreboard and turn timer ──
// board: {players: [{name, score}], turn, secs (turn length), on (timer used), remaining (seconds left when
// frozen), running, at (local ms when `remaining` was last set)}. Only the host changes it; the others copy
// snapshots, so every tablet counts down from the moment it received the snapshot.

function newBoard(names, secs, on, now) {
    var list = []
    for (var i = 0; i < names.length && i < 6; i++) list.push({ name: String(names[i] || ("Player " + (i + 1))), score: 0 })
    var s = clampInt(secs, 5, 3600, 60)
    return { players: list, turn: 0, secs: s, on: !!on, remaining: s, running: false, at: now }
}

function clampInt(v, lo, hi, dflt) {
    var n = Math.round(Number(v))
    if (!isFinite(n)) return dflt
    return Math.max(lo, Math.min(hi, n))
}

function remainingNow(b, now) {
    if (!b) return 0
    if (!b.running) return b.remaining
    return Math.max(0, b.remaining - (now - b.at) / 1000)
}

function freeze(b, now) {
    var c = copyBoard(b)
    c.remaining = remainingNow(b, now)
    c.at = now
    return c
}

function copyBoard(b) {
    var c = {}
    for (var k in b) c[k] = b[k]
    c.players = b.players.map(function (p) { return { name: p.name, score: p.score } })
    return c
}

// Apply one operation. Returns the new board (the old one is not changed).
function reduceBoard(b, op, now) {
    if (!op) return b
    if (op.op === "newGame") {
        var names = op.names && op.names.length >= 2 ? op.names : ["Player 1", "Player 2"]
        return newBoard(names, op.secs, op.on, now)
    }
    if (!b) return b
    var nb = freeze(b, now)
    var n = nb.players.length
    var i = Math.round(Number(op.i))
    switch (op.op) {
    case "score":
        if (i >= 0 && i < n) nb.players[i].score += clampInt(op.d, -999, 999, 0)
        return nb
    case "set":
        if (i >= 0 && i < n) nb.players[i].score = clampInt(op.v, -9999, 9999, 0)
        return nb
    case "next":
        nb.turn = (nb.turn + 1) % n
        nb.remaining = nb.secs
        nb.running = nb.on
        nb.at = now
        return nb
    case "pause":
        nb.running = false
        return nb
    case "resume":
        nb.running = nb.on && nb.remaining > 0
        nb.at = now
        return nb
    case "timer":
        nb.secs = clampInt(op.secs, 5, 3600, nb.secs)
        nb.on = !!op.on
        nb.remaining = nb.secs
        nb.running = false
        return nb
    case "reset":
        for (var p = 0; p < n; p++) nb.players[p].score = 0
        nb.turn = 0
        nb.remaining = nb.secs
        nb.running = false
        return nb
    }
    return b
}

// What the host sends to everyone: the timer frozen at `now`, without the host's clock.
function snapshot(b, now) {
    if (!b) return null
    var f = freeze(b, now)
    delete f.at
    return f
}

function adopt(snap, now) {
    if (!snap || !snap.players) return null
    var c = copyBoard(snap)
    c.at = now
    return c
}

// "m:ss" for a number of seconds (rounded up, so 0.4 s left shows 0:01).
function clock(seconds) {
    var s = Math.max(0, Math.ceil(seconds || 0))
    var m = Math.floor(s / 60)
    var r = s % 60
    return m + ":" + (r < 10 ? "0" + r : String(r))
}

var TIMER_CHOICES = [0, 30, 60, 90, 120, 300]

// The next choice after `secs` in the list (0 means the timer is off).
function nextTimerChoice(secs) {
    var i = TIMER_CHOICES.indexOf(secs)
    return TIMER_CHOICES[(i + 1) % TIMER_CHOICES.length]
}

// ── Presenter mode ──
// deck: {names: [file names in the slides folder], slide: index shown}

function newDeck(names) {
    return { names: names.slice(0), slide: 0 }
}

function goSlide(deck, n) {
    if (!deck || !deck.names.length) return deck
    var c = { names: deck.names, slide: clampInt(n, 0, deck.names.length - 1, 0) }
    return c
}

if (typeof module !== "undefined") module.exports = {
    CHUNK: CHUNK, WARN_BYTES: WARN_BYTES, MIN_FREE: MIN_FREE, CATS: CATS,
    category: category, extOf: extOf, categoryForFile: categoryForFile, listPatterns: listPatterns,
    destRel: destRel, safeName: safeName, uniqueName: uniqueName, formatSize: formatSize,
    sizeWarning: sizeWarning, chunkCount: chunkCount, chunkOffset: chunkOffset, percent: percent,
    routeAtHost: routeAtHost, forTablet: forTablet, envelope: envelope,
    newBoard: newBoard, remainingNow: remainingNow, reduceBoard: reduceBoard, snapshot: snapshot,
    adopt: adopt, clock: clock, TIMER_CHOICES: TIMER_CHOICES, nextTimerChoice: nextTimerChoice,
    newDeck: newDeck, goSlide: goSlide, clampInt: clampInt }
