const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const { SAMPLES } = load("MusicSamples")

test("sample songs: at least six, each complete", () => {
    assert.ok(Array.isArray(SAMPLES))
    assert.ok(SAMPLES.length >= 6, "6+ samples")
    for (const s of SAMPLES) {
        assert.match(s.url, /^https:\/\/\S+$/, "https url: " + s.url)
        assert.match(s.file, /^[A-Za-z0-9_-]+\.mp3$/, "safe file name: " + s.file)
        assert.ok(typeof s.title === "string" && s.title.length > 0, "title")
        assert.ok(typeof s.artist === "string" && s.artist.length > 0, "artist")
        assert.ok(typeof s.licence === "string" && s.licence.length > 0, "licence")
    }
})

test("sample songs: no duplicate files or urls", () => {
    assert.equal(new Set(SAMPLES.map(s => s.file)).size, SAMPLES.length)
    assert.equal(new Set(SAMPLES.map(s => s.url)).size, SAMPLES.length)
})

test("sample songs: CC BY tracks carry their attribution", () => {
    for (const s of SAMPLES) {
        if (/Attribution|CC BY/i.test(s.licence)) assert.ok(s.licence.indexOf(s.title) >= 0 && s.licence.indexOf(s.artist) >= 0, s.file)
    }
})
