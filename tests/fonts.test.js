const test = require("node:test")
const assert = require("node:assert")
const fs = require("fs")
const path = require("path")
const { QML_DIR } = require("./run.js")

function qmlFiles(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap(e =>
    e.isDirectory() ? qmlFiles(path.join(dir, e.name)) : e.name.endsWith(".qml") ? [path.join(dir, e.name)] : [])
}

// Settings › Fonts only works if every screen asks root.serif / root.sans instead of naming the font
test("no QML names the two built-in fonts directly (except the defaults in Main.qml)", () => {
  const bad = []
  for (const f of qmlFiles(QML_DIR)) {
    fs.readFileSync(f, "utf8").split("\n").forEach((line, i) => {
      if (/EB Garamond|Noto Sans(?! JP)/.test(line) && !/fontOr\(|property string builtIn:/.test(line)) bad.push(path.relative(QML_DIR, f) + ":" + (i + 1))
    })
  }
  assert.deepStrictEqual(bad, [])
})

test("the Fonts page is in the app list and the font settings fall back to the built-ins", () => {
  const main = fs.readFileSync(path.join(QML_DIR, "Main.qml"), "utf8")
  assert.ok(main.includes('["Fonts", "app:Fonts"]'))
  assert.ok(fs.existsSync(path.join(QML_DIR, "Fonts.qml")))
  assert.match(main, /serif: fontOr\(setting\("fonts\.serif", ""\), "EB Garamond"\)/)
  assert.match(main, /sans: fontOr\(setting\("fonts\.sans", ""\), "Noto Sans"\)/)
})

// Settings › Fonts › Text size only works if every text size goes through root.fs
test("every font.pixelSize goes through root.fs (except the symbol fonts)", () => {
  const bad = []
  for (const f of qmlFiles(QML_DIR)) {
    fs.readFileSync(f, "utf8").split("\n").forEach((line, i) => {
      if (/font\.pixelSize:/.test(line) && !/font\.pixelSize:\s*root\.fs\(/.test(line) && !/DejaVu|Noto Sans JP/.test(line))
        bad.push(path.relative(QML_DIR, f) + ":" + (i + 1))
    })
  }
  assert.deepStrictEqual(bad, [])
})
