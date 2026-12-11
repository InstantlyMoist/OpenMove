// Language files (rmshell/qml/i18n/*.json, docs/languages.md): valid, named, placeholders kept, en.json up to date.
const test = require("node:test")
const assert = require("node:assert")
const fs = require("node:fs")
const path = require("node:path")
const { execFileSync } = require("node:child_process")
const { QML_DIR } = require("./run")

const DIR = path.join(QML_DIR, "i18n")
const langs = fs.readdirSync(DIR).filter(f => f.endsWith(".json"))
const holes = s => (s.match(/%[1-9]/g) || []).sort().join(",")

test("every language file is valid JSON with a name and string values", () => {
    for (const f of langs) {
        const d = JSON.parse(fs.readFileSync(path.join(DIR, f), "utf8"))
        assert.ok(typeof d._name === "string" && d._name, f + " has no _name")
        for (const [k, v] of Object.entries(d)) assert.strictEqual(typeof v, "string", f + ": " + k)
    }
})

test("translations never show a ##context", () => {
    for (const f of langs) {
        const d = JSON.parse(fs.readFileSync(path.join(DIR, f), "utf8"))
        for (const [k, v] of Object.entries(d)) if (f !== "en.json" && !k.startsWith("_")) assert.ok(!v.includes("##"), f + ": " + k)
    }
})

test("translations keep every %n of their key", () => {
    for (const f of langs) {
        const d = JSON.parse(fs.readFileSync(path.join(DIR, f), "utf8"))
        for (const [k, v] of Object.entries(d)) if (!k.startsWith("_") && v) assert.strictEqual(holes(v), holes(k), f + ": " + JSON.stringify(k) + " -> " + JSON.stringify(v))
    }
})

test("en.json has every string marked in the code (run: node scripts/i18n.js extract)", () => {
    const want = JSON.parse(execFileSync("node", [path.join(__dirname, "..", "scripts", "i18n.js"), "keys"], { maxBuffer: 64 << 20 }))
    const have = Object.keys(JSON.parse(fs.readFileSync(path.join(DIR, "en.json"), "utf8"))).filter(k => !k.startsWith("_"))
    assert.deepStrictEqual(have.sort(), want.sort(), "en.json is out of date: run node scripts/i18n.js extract")
})

test("dates go through root.fmtDate so day and month names follow the language", () => {
    const bad = []
    const walk = d => { for (const e of fs.readdirSync(d, { withFileTypes: true })) {
        const p = path.join(d, e.name)
        if (e.isDirectory()) walk(p)
        else if (e.name.endsWith(".qml") && /\bQt\.format(Date|DateTime|Time)\(/.test(fs.readFileSync(p, "utf8"))) bad.push(path.relative(QML_DIR, p))
    } }
    walk(QML_DIR)
    assert.deepStrictEqual(bad, [])
})
