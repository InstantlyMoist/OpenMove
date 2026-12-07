const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const F = load("Format")

test("temp: Celsius and Fahrenheit, rounded, with a dash for missing values", () => {
    assert.equal(F.temp(20, false), "20°")
    assert.equal(F.temp(20, true), "68°")
    assert.equal(F.temp(-10, true), "14°")
    assert.equal(F.temp(21.6, false), "22°")
    assert.equal(F.temp(undefined, false), "–")
    assert.equal(F.temp(null, true), "–")
    assert.equal(F.temp(NaN, false), "–")
})

test("tempUnit: names the chosen unit", () => {
    assert.equal(F.tempUnit(false), "°C")
    assert.equal(F.tempUnit(true), "°F")
})

test("dist: kilometres and miles, one decimal below 10 units, whole numbers above", () => {
    assert.equal(F.dist(12.345, false), "12 km")
    assert.equal(F.dist(3.456, false), "3.5 km")
    assert.equal(F.dist(100, true), "62 mi")
    assert.equal(F.dist(10, true), "6.2 mi")
    assert.equal(F.dist(3.456, false, 2), "3.46 km")
})

test("speed: km/h and mph, rounded", () => {
    assert.equal(F.speed(50, false), "50 km/h")
    assert.equal(F.speed(100, true), "62 mph")
    assert.equal(F.speed(0, true), "0 mph")
})

test("rain: millimetres and inches", () => {
    assert.equal(F.rain(2, false), "2.0 mm")
    assert.equal(F.rain(2.54, true), "0.10 in")
})

test("distM: metres and feet below a kilometre, km and miles above", () => {
    assert.equal(F.distM(500, false), "500 m")
    assert.equal(F.distM(1500, false), "1.5 km")
    assert.equal(F.distM(100, true), "328 ft")
    assert.equal(F.distM(2000, true), "1.2 mi")
})

test("clockPattern: 24-hour or 12-hour with AM/PM", () => {
    assert.equal(F.clockPattern(true), "HH:mm")
    assert.equal(F.clockPattern(false), "h:mm AP")
})

test("datePattern: short, long and full styles for each region format", () => {
    assert.equal(F.datePattern("short", "dmy"), "d MMM yyyy")
    assert.equal(F.datePattern("short", "mdy"), "MMM d, yyyy")
    assert.equal(F.datePattern("short", "ymd"), "yyyy-MM-dd")
    assert.equal(F.datePattern("long", "dmy"), "dddd d MMMM")
    assert.equal(F.datePattern("long", "mdy"), "dddd MMMM d")
    assert.equal(F.datePattern("long", "ymd"), "dddd yyyy-MM-dd")
    assert.equal(F.datePattern("full", "dmy"), "d MMMM yyyy")
    assert.equal(F.datePattern("full", "mdy"), "MMMM d, yyyy")
    assert.equal(F.datePattern("full", "ymd"), "yyyy-MM-dd")
})

test("minutesOf: 'HH:mm' to minutes since midnight, -1 when malformed", () => {
    assert.equal(F.minutesOf("00:00"), 0)
    assert.equal(F.minutesOf("07:45"), 465)
    assert.equal(F.minutesOf("23:59"), 1439)
    assert.equal(F.minutesOf(""), -1)
    assert.equal(F.minutesOf(undefined), -1)
    assert.equal(F.minutesOf("0745"), -1)
})

test("hourLabel: 24-hour keeps the hour, 12-hour gives 3p / 12a style labels", () => {
    assert.equal(F.hourLabel("15", true), "15")
    assert.equal(F.hourLabel("15", false), "3p")
    assert.equal(F.hourLabel("0", false), "12a")
    assert.equal(F.hourLabel("12", false), "12p")
    assert.equal(F.hourLabel("9", false), "9a")
})

test("caps: upper-cases text and tolerates null and undefined", () => {
    assert.equal(F.caps("easy"), "EASY")
    assert.equal(F.caps(null), "")
    assert.equal(F.caps(undefined), "")
    assert.equal(F.caps(7), "7")
})

test("tempColor: colour bands from freezing to hot", () => {
    assert.equal(F.tempColor(-5), "#1f5fbf")
    assert.equal(F.tempColor(0), "#1f5fbf")
    assert.equal(F.tempColor(5), "#3f8fd0")
    assert.equal(F.tempColor(12), "#178a3c")
    assert.equal(F.tempColor(20), "#e09a00")
    assert.equal(F.tempColor(30), "#d4141c")
})

test("dayOfYear: 1 January is day 1, 31 December is day 365 (or 366 in leap years)", () => {
    assert.equal(F.dayOfYear(new Date(2026, 0, 1)), 1)
    assert.equal(F.dayOfYear(new Date(2026, 1, 1)), 32)
    assert.equal(F.dayOfYear(new Date(2026, 11, 31)), 365)
    assert.equal(F.dayOfYear(new Date(2028, 11, 31)), 366)
})

test("dayOfYear: stays right across the spring daylight-saving change (local time zones)", () => {
    // In zones that change clocks, the spring day is 23 hours long, so a floored day count comes out one short.
    assert.equal(F.dayOfYear(new Date(2026, 2, 10)), 69)
    assert.equal(F.dayOfYear(new Date(2026, 2, 30)), 89)
    assert.equal(F.dayOfYear(new Date(2026, 9, 30)), 303)
})

test("sameDay: compares calendar dates, ignoring the time", () => {
    assert.equal(F.sameDay(new Date(2026, 4, 3, 0, 1), new Date(2026, 4, 3, 23, 59)), true)
    assert.equal(F.sameDay(new Date(2026, 4, 3), new Date(2026, 4, 4)), false)
    assert.equal(F.sameDay(new Date(2026, 4, 3), new Date(2025, 4, 3)), false)
})

test("isoWeek: week numbers at the year boundaries", () => {
    assert.equal(F.isoWeek(new Date(2026, 0, 1)), 1, "2026-01-01 is in week 1")
    assert.equal(F.isoWeek(new Date(2027, 0, 1)), 53, "2027-01-01 is week 53 of 2026")
    assert.equal(F.isoWeek(new Date(2026, 11, 31)), 53, "2026-12-31 is week 53")
    assert.equal(F.isoWeek(new Date(2024, 11, 30)), 1, "2024-12-30 is week 1 of 2025")
    assert.equal(F.isoWeek(new Date(2026, 5, 15)), 25, "mid-June 2026")
})

test("rainSummary: no data, dry, raining throughout, and rain starting or stopping", () => {
    const hm = t => t
    const steps = mm => mm.map((v, i) => ({ time: "t" + i, mmh: v }))
    assert.equal(F.rainSummary([], hm), "No radar data")
    assert.equal(F.rainSummary(null, hm), "No radar data")
    assert.equal(F.rainSummary(steps([0, 0, 0, 0]), hm), "Dry for the next 2 hours")
    assert.equal(F.rainSummary(steps([0.5, 1, 2, 0.3]), hm), "Rain for the next 2 hours")
    assert.equal(F.rainSummary(steps([0.5, 0.2, 0, 0]), hm), "Raining · dry from t2")
    assert.equal(F.rainSummary(steps([0, 0, 1, 1]), hm), "Rain from t2")
})
