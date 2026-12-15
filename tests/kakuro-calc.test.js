const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const KC = load("KakuroCalc")

function press(keys) {
    let s = KC.init()
    for (const k of keys) {
        if (/\d/.test(k)) s = KC.digit(s, Number(k))
        else if (k === "+" || k === "-") s = KC.operator(s, k)
        else if (k === "=") s = KC.equals(s)
        else if (k === "<") s = KC.back(s)
    }
    return s
}

test("Kakuro calc: adds and subtracts in order", () => {
    assert.equal(KC.text(press("12+9=")), "21")
    assert.equal(KC.text(press("30-7-8=")), "15")
    assert.equal(KC.text(press("9-12=")), "-3")
})
test("Kakuro calc: chaining operators shows the running total", () => {
    assert.equal(KC.text(press("7+8+")), "15 + ")
    assert.equal(KC.text(press("7+8-")), "15 − ")
})
test("Kakuro calc: typing after = starts a new sum; = continues nothing", () => {
    assert.equal(KC.text(press("5+5=3")), "3")
    assert.equal(KC.text(press("5+5=+2=")), "12")
})
test("Kakuro calc: display, leading zero, length cap, back", () => {
    assert.equal(KC.text(KC.init()), "0")
    assert.equal(KC.text(press("007")), "7")
    assert.equal(KC.text(press("12345678901")), "123456789")
    assert.equal(KC.text(press("123<")), "12")
    assert.equal(KC.text(press("4+<")), "4")
    assert.equal(KC.text(press("-5=")), "-5")  // a leading "-" starts from 0
})
