const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const A = load("Astro")

const SYNODIC = 29.530588853
const DAY = 86400000

// Distance in days between a moon age and a target age, allowing for the wrap-around at the new moon.
function ageGap(age, target) {
    const d = Math.abs(age - target) % SYNODIC
    return Math.min(d, SYNODIC - d)
}

test("moonAge: stays within one synodic month", () => {
    for (let i = 0; i < 60; i++) {
        const age = A.moonAge(new Date(2026, 0, 1 + i * 3))
        assert.ok(age >= 0 && age < SYNODIC, `age ${age}`)
    }
})

test("moonAge: the reference new moon of 6 January 2000 is age 0", () => {
    assert.ok(ageGap(A.moonAge(new Date(Date.UTC(2000, 0, 6, 18, 14))), 0) < 0.001)
})

test("moonAge: near the new moon of 2026-01-18 (about 19:52 UTC)", () => {
    const newMoon = Date.UTC(2026, 0, 18, 19, 52)
    assert.ok(ageGap(A.moonAge(new Date(newMoon)), 0) <= 1, "at the new moon")
    assert.ok(ageGap(A.moonAge(new Date(newMoon - DAY)), 0) <= 2, "a day before")
    assert.ok(ageGap(A.moonAge(new Date(newMoon + DAY)), 0) <= 2, "a day after")
})

test("moonAge: near the full moon of 2026-01-03 (about 10:03 UTC)", () => {
    const full = Date.UTC(2026, 0, 3, 10, 3)
    assert.ok(ageGap(A.moonAge(new Date(full)), SYNODIC / 2) <= 1, "at the full moon")
    assert.ok(ageGap(A.moonAge(new Date(full - DAY)), SYNODIC / 2) <= 2, "a day before")
    assert.ok(ageGap(A.moonAge(new Date(full + DAY)), SYNODIC / 2) <= 2, "a day after")
})

test("moonName: the phase at the new and full moon of January 2026", () => {
    const newMoon = Date.UTC(2026, 0, 18, 19, 52)
    const full = Date.UTC(2026, 0, 3, 10, 3)
    assert.equal(A.moonName(A.moonAge(new Date(newMoon))), "NEW MOON")
    assert.equal(A.moonName(A.moonAge(new Date(full))), "FULL MOON")
    assert.equal(A.moonName(A.moonAge(new Date(full + DAY))), "FULL MOON")
    assert.equal(A.moonName(A.moonAge(new Date(newMoon - DAY))), "NEW MOON")
})

test("moonName: each band maps to its phase name", () => {
    const cases = [
        [0, "NEW MOON"], [1, "NEW MOON"], [3, "WAXING CRESCENT"], [7, "FIRST QUARTER"], [10, "WAXING GIBBOUS"],
        [14, "FULL MOON"], [18, "WANING GIBBOUS"], [22, "LAST QUARTER"], [25, "WANING CRESCENT"], [29, "NEW MOON"],
    ]
    for (const [age, name] of cases) assert.equal(A.moonName(age), name, `age ${age}`)
})
