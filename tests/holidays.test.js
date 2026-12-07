const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const H = load("Holidays")

// Local calendar date as YYYY-MM-DD, so comparisons don't depend on the machine's time zone.
const ymd = d => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`
function dateOf(region, y, name) {
    const h = H.holidays(region, y).find(x => x[1] === name)
    assert.ok(h, `${region} ${y} has no holiday named "${name}"`)
    return ymd(h[0])
}

test("easter: known Gregorian Easter Sundays", () => {
    const cases = { 2024: "2024-03-31", 2025: "2025-04-20", 2026: "2026-04-05", 2027: "2027-03-28", 2030: "2030-04-21", 2038: "2038-04-25" }
    for (const [y, want] of Object.entries(cases)) assert.equal(ymd(H.easter(+y)), want, `Easter ${y}`)
})

test("holidays: region none has no holidays", () => {
    assert.deepEqual(H.holidays("none", 2026), [])
})

test("holidays: every region lists plausible 2026 holidays, all inside 2026", () => {
    for (const r of ["uk", "us", "nl", "de", "fr", "be", "ca", "au", "ie", "es", "it", "at", "ch"]) {
        const hs = H.holidays(r, 2026)
        assert.ok(hs.length >= 5, `${r} has ${hs.length} holidays`)
        for (const [d, name] of hs) assert.equal(d.getFullYear(), 2026, `${r}: ${name} falls in 2026`)
    }
})

test("holidays: New Year's Day is listed in every region except none", () => {
    for (const r of ["uk", "us", "nl", "de", "fr", "be", "ca", "au", "ie", "es", "it", "at", "ch"]) {
        assert.ok(H.holidays(r, 2026).some(x => ymd(x[0]) === "2026-01-01"), `${r} has 1 January`)
    }
})

test("holidays: US 2026 dates", () => {
    assert.equal(dateOf("us", 2026, "Thanksgiving"), "2026-11-26")
    assert.equal(dateOf("us", 2026, "Memorial Day"), "2026-05-25")
    assert.equal(dateOf("us", 2026, "Martin Luther King Jr. Day"), "2026-01-19")
    assert.equal(dateOf("us", 2026, "Presidents' Day"), "2026-02-16")
    assert.equal(dateOf("us", 2026, "Labor Day"), "2026-09-07")
    assert.equal(dateOf("us", 2026, "Columbus Day"), "2026-10-12")
    assert.equal(dateOf("us", 2026, "Independence Day"), "2026-07-04")
})

test("holidays: UK 2026 bank holidays", () => {
    assert.equal(dateOf("uk", 2026, "Early May bank holiday"), "2026-05-04")
    assert.equal(dateOf("uk", 2026, "Spring bank holiday"), "2026-05-25")
    assert.equal(dateOf("uk", 2026, "Summer bank holiday"), "2026-08-31")
    assert.equal(dateOf("uk", 2026, "Good Friday"), "2026-04-03")
})

test("holidays: NL King's Day moves off Sunday", () => {
    assert.equal(dateOf("nl", 2026, "King's Day"), "2026-04-27") // a Monday
    assert.equal(dateOf("nl", 2025, "King's Day"), "2025-04-26") // 27 April 2025 is a Sunday, so the code moves it to the 26th
})

test("holidays: DE, FR, Canada, Ireland, Australia dates", () => {
    assert.equal(dateOf("de", 2026, "Tag der Deutschen Einheit"), "2026-10-03")
    assert.equal(dateOf("fr", 2026, "Fete nationale"), "2026-07-14")
    assert.equal(dateOf("ca", 2026, "Victoria Day"), "2026-05-18")
    assert.equal(dateOf("ie", 2026, "St Brigid's Day"), "2026-02-02")
    assert.equal(dateOf("ie", 2030, "St Brigid's Day"), "2030-02-01") // a Friday, so it stays on the 1st
    assert.equal(dateOf("au", 2026, "ANZAC Day"), "2026-04-25")
})

test("holidays: Easter-based dates follow Easter Sunday", () => {
    assert.equal(dateOf("de", 2026, "Karfreitag"), "2026-04-03")
    assert.equal(dateOf("de", 2026, "Ostermontag"), "2026-04-06")
    assert.equal(dateOf("de", 2026, "Christi Himmelfahrt"), "2026-05-14")
    assert.equal(dateOf("de", 2026, "Pfingstmontag"), "2026-05-25")
})

test("nextHoliday: today, tomorrow and days ahead", () => {
    const tomorrow = H.nextHoliday("us", new Date(2026, 10, 25))
    assert.equal(ymd(tomorrow[0]), "2026-11-26")
    assert.equal(tomorrow[1], "Thanksgiving")
    assert.equal(tomorrow[2], "tomorrow")

    const today = H.nextHoliday("us", new Date(2026, 4, 25))
    assert.equal(ymd(today[0]), "2026-05-25")
    assert.equal(today[2], "today")
    assert.equal(today[3], 0)

    const later = H.nextHoliday("uk", new Date(2026, 11, 20))
    assert.equal(ymd(later[0]), "2026-12-25")
    assert.equal(later[2], "in 5 days")
})

test("nextHoliday: null for region none and when nothing is within 60 days", () => {
    assert.equal(H.nextHoliday("none", new Date(2026, 0, 1)), null)
    // Canada's next holiday after New Year's Day 2026 is Good Friday (3 April), 91 days away.
    assert.equal(H.nextHoliday("ca", new Date(2026, 0, 2)), null)
})

test("nextHoliday: looks into next year across the year boundary", () => {
    const n = H.nextHoliday("ie", new Date(2026, 11, 28))
    assert.equal(ymd(n[0]), "2027-01-01")
    assert.equal(n[1], "New Year's Day")
})
