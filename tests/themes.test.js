const test = require("node:test")
const assert = require("node:assert")
const fs = require("fs")
const path = require("path")
const { load, QML_DIR } = require("./run.js")
const Th = load("Themes")

test("theme ids are unique and newspaper comes first", () => {
  const ids = Th.THEMES.map(t => t.id)
  assert.strictEqual(ids[0], "newspaper")
  assert.strictEqual(new Set(ids).size, ids.length)
  assert.strictEqual(Th.byId("nope"), null)
})

test("every theme has its pages and a preview", () => {
  for (const t of Th.THEMES) {
    assert.ok(t.name && t.blurb, t.id)
    if (t.id === "newspaper") { assert.ok(fs.existsSync(path.join(QML_DIR, "themes", "newspaper.png"))); continue }
    for (const f of [t.home, t.apps, "preview.png"].filter(Boolean))
      assert.ok(fs.existsSync(path.join(QML_DIR, "themes", t.id, f)), t.id + "/" + f)
  }
})
