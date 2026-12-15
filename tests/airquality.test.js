const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const A = load("AirQualityLib")

test("cacheName: one safe file name per place", () => {
    assert.equal(A.cacheName(52.3676, 4.9041), "air_quality_52p37_4p90")
    assert.equal(A.cacheName(-33.87, 151.21), "air_quality_-33p87_151p21")
    assert.match(A.cacheName(-0.5, -122.4), /^[A-Za-z0-9_-]+$/)
    assert.notEqual(A.cacheName(52.37, 4.9), A.cacheName(52.37, 5.9))
})
test("url rounds the coordinates", () => {
    assert.match(A.url(52.3676, 4.9041), /latitude=52\.37&longitude=4\.90&/)
})
