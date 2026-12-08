// The QR encoder (qml/QrCode.js) against reference codes made by the Python "qrcode" package (same text, error
// correction and mask, byte mode), compared by a hash of the module grid. Regenerate: see the fixture's maker in git log.
const test = require("node:test")
const assert = require("node:assert")
const crypto = require("node:crypto")
const path = require("node:path")
const Q = require("./hints-load.js").loadAll("QrCode")
const cases = require(path.join(__dirname, "fixtures", "qr-reference.json"))

for (const c of cases) {
    test(`QR: ${c.text.length} chars, ${c.ecl}, mask ${c.mask} -> version ${c.version}`, () => {
        // the reference picked its version for this error correction alone, so ask for exactly that
        const q = Q.encode(c.text, c.ecl === "L" ? "L" : "Monly", c.mask)
        assert.ok(q)
        assert.equal(q.version, c.version)
        assert.equal(q.size, c.size)
        const rows = q.dark.map(d => (d ? "1" : "0")).join("")
        assert.equal(crypto.createHash("sha256").update(rows).digest("hex"), c.sha256)
    })
}

test("QR: picks a mask by itself, and refuses text that can't fit", () => {
    const q = Q.encode("https://github.com/InstantlyMoist/OpenMove/issues/new")
    assert.ok(q.mask >= 0 && q.mask <= 7)
    assert.equal(q.dark.length, q.size * q.size)
    assert.equal(Q.encode("z".repeat(3000)), null)
})
