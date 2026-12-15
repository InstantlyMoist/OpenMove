.pragma library
// Tiny add/subtract calculator for the Kakuro page. State: { acc, op, entry, done }.
//   acc    number carried so far (null = none), op "+" or "-" waiting for the next number,
//   entry  digits being typed (string), done  true right after "=" (the display shows the result).
function init() { return { acc: null, op: "", entry: "", done: false } }

function apply(a, op, b) { return op === "-" ? a - b : a + b }

function digit(s, d) {
    var base = s.done ? init() : s
    var e = base.entry === "0" ? String(d) : base.entry + d
    if (e.length > 9) return base
    return { acc: base.acc, op: base.op, entry: e, done: false }
}

function operator(s, op) {
    var acc = s.acc, e = s.entry
    if (e !== "") acc = (acc !== null && s.op) ? apply(acc, s.op, Number(e)) : Number(e)
    else if (acc === null) acc = 0
    return { acc: acc, op: op, entry: "", done: false }
}

function equals(s) {
    if (s.acc === null || !s.op || s.entry === "") return s
    return { acc: apply(s.acc, s.op, Number(s.entry)), op: "", entry: "", done: true }
}

// Delete the last typed digit (or the pending operator when no digits are typed).
function back(s) {
    if (s.done) return init()
    if (s.entry !== "") return { acc: s.acc, op: s.op, entry: s.entry.slice(0, -1), done: false }
    if (s.op) return { acc: s.acc, op: "", entry: s.acc === null ? "" : String(s.acc), done: false, }
    return s
}

function text(s) {
    var sym = s.op === "-" ? "−" : "+"
    if (s.done) return String(s.acc)
    if (s.acc !== null && s.op) return s.acc + " " + sym + (s.entry !== "" ? " " + s.entry : " ")
    return s.entry !== "" ? s.entry : "0"
}

if (typeof module !== "undefined") module.exports = { init: init, digit: digit, operator: operator, equals: equals, back: back, text: text }
