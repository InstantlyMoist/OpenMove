// Loads a QML-side library that has no `typeof module` export guard (Cards.js, GinRummy.js, LiarsLib.js, ...) by
// compiling it with an export line appended, so the hint tests can use the game's own helpers without touching them.
const fs = require("node:fs")
const path = require("node:path")
const Module = require("node:module")
const { QML_DIR } = require("./run.js")

function loadAll(name) {
    const file = path.join(QML_DIR, name + ".js")
    let src = fs.readFileSync(file, "utf8").replace(/^\s*\.pragma library[^\n]*\n?/, "")
    const fns = [...src.matchAll(/^function\s+([A-Za-z0-9_]+)/gm)].map((m) => m[1])
    const vars = [...src.matchAll(/^var\s+([A-Za-z0-9_]+)/gm)].map((m) => m[1])
    src += "\nmodule.exports = {" + fns.concat(vars).map((n) => n + ": " + n).join(",") + "}\n"
    const mod = new Module(file, module)
    mod.filename = file
    mod.paths = Module._nodeModulePaths(path.dirname(file))
    mod._compile(src, file)
    return mod.exports
}
module.exports = { loadAll }
