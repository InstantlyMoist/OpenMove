.pragma library
// Expression parser for the Graph app (no eval). Returns {f: function(x), err: ""}.
// errors are shown via root.t() in Graph.qml:
// t: "unknown '%1'"  // t: "bad character '%1'"  // t: "unfinished expression"  // t: "missing )"
// t: "%1 needs an argument"  // t: "unexpected '%1'"  // t: "syntax error"
var FN = { sin: Math.sin, cos: Math.cos, tan: Math.tan, sqrt: Math.sqrt, abs: Math.abs,
           log: Math.log10, ln: Math.log, exp: Math.exp }
var NAMES = ["sqrt", "sin", "cos", "tan", "abs", "log", "exp", "ln", "pi", "x", "e"]

function tokenize(s) {
    s = s.toLowerCase().replace(/π/g, "pi").replace(/√/g, "sqrt").replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/\s+/g, "")
    var out = [], i = 0
    while (i < s.length) {
        var rest = s.slice(i), m
        if ((m = /^(\d+\.?\d*|\.\d+)/.exec(rest))) { out.push({ t: "num", v: parseFloat(m[1]) }); i += m[1].length }
        else if (/^[a-z]/.test(rest)) {
            var hit = null
            for (var k = 0; k < NAMES.length; k++) if (rest.indexOf(NAMES[k]) === 0) { hit = NAMES[k]; break }
            if (!hit) throw "unknown '" + rest.match(/^[a-z]+/)[0] + "'"
            out.push({ t: "id", v: hit }); i += hit.length
        }
        else if ("+-*/^()".indexOf(rest[0]) >= 0) { out.push({ t: "op", v: rest[0] }); i++ }
        else throw "bad character '" + rest[0] + "'"
    }
    return out
}

function parse(src) {
    if (!src || !src.trim()) return { f: null, err: "" }
    try {
        var tk = tokenize(src), p = 0
        var expr, term, unary, power, atom
        var peek = function () { return tk[p] }
        var isOp = function (v) { return p < tk.length && tk[p].t === "op" && tk[p].v === v }
        var startsOperand = function () {
            if (p >= tk.length) return false
            var t = tk[p]
            return t.t === "num" || t.t === "id" || (t.t === "op" && t.v === "(")
        }
        expr = function () {
            var a = term()
            while (isOp("+") || isOp("-")) {
                var op = tk[p++].v, b = term(), l = a
                a = op === "+" ? (function (l, b) { return function (x) { return l(x) + b(x) } })(l, b)
                               : (function (l, b) { return function (x) { return l(x) - b(x) } })(l, b)
            }
            return a
        }
        term = function () {
            var a = unary()
            for (;;) {
                if (isOp("*")) { p++; a = (function (l, b) { return function (x) { return l(x) * b(x) } })(a, unary()) }
                else if (isOp("/")) { p++; a = (function (l, b) { return function (x) { return l(x) / b(x) } })(a, unary()) }
                else if (startsOperand()) a = (function (l, b) { return function (x) { return l(x) * b(x) } })(a, power())
                else break
            }
            return a
        }
        unary = function () {
            if (isOp("-")) { p++; var u = unary(); return function (x) { return -u(x) } }
            if (isOp("+")) { p++; return unary() }
            return power()
        }
        power = function () {
            var a = atom()
            if (isOp("^")) { p++; var b = unary(); return function (x) { return Math.pow(a(x), b(x)) } }
            return a
        }
        atom = function () {
            var t = tk[p]
            if (!t) throw "unfinished expression"
            if (t.t === "num") { p++; var v = t.v; return function () { return v } }
            if (t.t === "op" && t.v === "(") {
                p++; var e = expr()
                if (!isOp(")")) throw "missing )"
                p++; return e
            }
            if (t.t === "id") {
                p++
                if (t.v === "x") return function (x) { return x }
                if (t.v === "pi") return function () { return Math.PI }
                if (t.v === "e") return function () { return Math.E }
                var fn = FN[t.v], arg
                if (isOp("(")) { p++; arg = expr(); if (!isOp(")")) throw "missing )"; p++ }
                else { if (!startsOperand() && !isOp("-")) throw t.v + " needs an argument"; arg = isOp("-") ? unary() : power() }
                return function (x) { return fn(arg(x)) }
            }
            throw "unexpected '" + t.v + "'"
        }
        var f = expr()
        if (p < tk.length) throw "unexpected '" + tk[p].v + "'"
        return { f: f, err: "" }
    } catch (e) {
        return { f: null, err: typeof e === "string" ? e : "syntax error" }
    }
}

// grid step (1, 2 or 5 × 10^n) giving roughly 4-8 lines over `range`
function niceStep(range) {
    var raw = range / 6, pw = Math.pow(10, Math.floor(Math.log(raw) / Math.LN10)), r = raw / pw
    return (r < 1.5 ? 1 : r < 3.5 ? 2 : r < 7.5 ? 5 : 10) * pw
}

function fmt(v) {
    if (!isFinite(v)) return "undefined"
    var a = Math.abs(v)
    if (a !== 0 && (a >= 1e6 || a < 1e-4)) return v.toExponential(3)
    return String(parseFloat(v.toPrecision(5)))
}
