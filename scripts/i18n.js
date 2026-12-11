#!/usr/bin/env node
// Languages: collect every translatable English string and check the language files.
//   node scripts/i18n.js extract   writes rmshell/qml/i18n/en.json (every key, English = English)
//   node scripts/i18n.js check     per language: how many keys are translated, missing, stale or have broken %1
//   node scripts/i18n.js missing nl   prints the untranslated keys of one language as JSON (for translating)
// A key is the first argument of root.t("…") in QML, or a `// t: "…"` comment (for sentences a JavaScript
// library builds, written as a template with %1, %2…). See docs/languages.md.
const fs = require("fs")
const path = require("path")

const QML = path.join(__dirname, "..", "rmshell", "qml")
const DIR = path.join(QML, "i18n")

function files(dir) {
    return fs.readdirSync(dir, { withFileTypes: true }).flatMap(e => {
        if (e.isDirectory()) return e.name === "i18n" || e.name === "dict" ? [] : files(path.join(dir, e.name))
        return /\.(qml|js)$/.test(e.name) ? [path.join(dir, e.name)] : []
    })
}

// a JS/QML string literal starting at src[i] (quote char), returns [value, endIndex] or null
function literal(src, i) {
    const q = src[i]
    let j = i + 1, raw = ""
    while (j < src.length && src[j] !== q) {
        if (src[j] === "\\") { raw += src[j] + src[j + 1]; j += 2; continue }
        if (src[j] === "\n") return null
        raw += src[j++]
    }
    if (j >= src.length) return null
    try { return [JSON.parse('"' + raw.replace(/\\'/g, "'").replace(/(^|[^\\])"/g, '$1\\"') + '"'), j + 1] } catch (e) { return null }
}

function extract() {
    const keys = new Map()   // key -> first place seen
    for (const f of files(QML)) {
        const src = fs.readFileSync(f, "utf8"), rel = path.relative(QML, f)
        const re = /root\.t\(\s*(["'])|\/\/\s*t:\s*(["'])/g
        let m
        while ((m = re.exec(src))) {
            const at = m.index + m[0].length - 1
            const lit = literal(src, at)
            if (!lit) continue
            const [k, end] = lit
            // root.t("a" + b) is not a key: only a literal followed by , or )
            if (m[1] && !/^\s*[,)]/.test(src.slice(end))) continue
            if (k && !keys.has(k)) keys.set(k, rel)
            // `// t: "a", "b", "c"` lists several keys
            let rest = end
            while (m[2]) {
                const sep = /^\s*,\s*(["'])/.exec(src.slice(rest))
                if (!sep) break
                const more = literal(src, rest + sep[0].length - 1)
                if (!more) break
                if (more[0] && !keys.has(more[0])) keys.set(more[0], rel)
                rest = more[1]
            }
        }
    }
    return keys
}

function load(code) { return JSON.parse(fs.readFileSync(path.join(DIR, code + ".json"), "utf8")) }
const holes = s => (s.match(/%[1-9]/g) || []).sort().join(",")

const cmd = process.argv[2]
if (cmd === "keys") {
    process.stdout.write(JSON.stringify([...extract().keys()].sort((a, b) => a.localeCompare(b))) + "\n")
} else if (cmd === "extract") {
    const keys = extract()
    const out = { _name: "English", _note: "Template: copy to <code>.json, set _name, translate the values. Keys stay English." }
    for (const k of [...keys.keys()].sort((a, b) => a.localeCompare(b))) out[k] = k.split("##")[0]
    fs.mkdirSync(DIR, { recursive: true })
    fs.writeFileSync(path.join(DIR, "en.json"), JSON.stringify(out, null, 1) + "\n")
    console.log(keys.size + " keys -> rmshell/qml/i18n/en.json")
} else if (cmd === "check" || cmd === "missing") {
    const en = load("en")
    const keys = Object.keys(en).filter(k => !k.startsWith("_"))
    const langs = fs.readdirSync(DIR).filter(f => f.endsWith(".json") && f !== "en.json").map(f => f.slice(0, -5))
    if (cmd === "missing") {
        const d = load(process.argv[3]), miss = {}
        for (const k of keys) if (!d[k]) miss[k] = ""
        process.stdout.write(JSON.stringify(miss, null, 1) + "\n")
    } else {
        let bad = 0
        for (const code of langs) {
            const d = load(code)
            const done = keys.filter(k => d[k]).length
            const stale = Object.keys(d).filter(k => !k.startsWith("_") && !(k in en))
            const broken = keys.filter(k => d[k] && holes(d[k]) !== holes(k))
            bad += broken.length
            console.log(`${code} (${d._name}): ${done}/${keys.length} translated, ${keys.length - done} missing, ${stale.length} stale, ${broken.length} with wrong %n`)
            for (const k of broken.slice(0, 10)) console.log("   wrong %n: " + JSON.stringify(k) + " -> " + JSON.stringify(d[k]))
        }
        process.exitCode = bad ? 1 : 0
    }
} else {
    console.log("usage: node scripts/i18n.js extract | check | missing <code>")
}
