// Loader for the pure JavaScript libraries in rmshell/qml. Each library starts with `.pragma library`
// (a QML directive Node doesn't know), so the loader drops that line and compiles the rest as a
// CommonJS module. The libraries end with a `typeof module !== "undefined"` guard that exports their functions.
const fs = require("node:fs")
const path = require("node:path")
const Module = require("node:module")

const QML_DIR = path.join(__dirname, "..", "rmshell", "qml")

function load(name) {
    const file = path.join(QML_DIR, name + ".js")
    const src = fs.readFileSync(file, "utf8").replace(/^\s*\.pragma library[^\n]*\n?/, "")
    const mod = new Module(file, module)
    mod.filename = file
    mod.paths = Module._nodeModulePaths(path.dirname(file))
    mod._compile(src, file)
    return mod.exports
}

module.exports = { load, QML_DIR }
