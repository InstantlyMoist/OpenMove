const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Sudoku")
const P = load("PartySudoku")
const Q = load("PartyQuiz")

function rng(seed) { let s = seed >>> 0; return () => (s = (s * 1664525 + 1013904223) >>> 0) / 4294967296 }

test("co-op sudoku: right entries count for the player, wrong ones do not fill", () => {
    const { sol, puz } = S.generate(40, rng(5))
    const st = P.create(puz, sol, ["a", "b"])
    const empty = puz.map((v, i) => (v ? -1 : i)).filter(i => i >= 0)
    const i = empty[0]
    assert.equal(P.fill(st, "a", i, sol[i]).ok, true)
    assert.equal(st.owner[i], "a")
    assert.equal(st.scores.a, 1)
    const j = empty[1]
    const wrongVal = sol[j] === 9 ? 1 : sol[j] + 1
    assert.equal(P.fill(st, "b", j, wrongVal).ok, false)
    assert.equal(st.grid[j], 0)
    assert.equal(st.wrong.b, 1)
    assert.equal(P.fill(st, "b", i, sol[i]).ok, false, "a filled square cannot be taken again")
    assert.equal(P.fill(st, "b", puz.findIndex(v => v), 1).ok, false, "givens cannot be changed")
})

test("co-op sudoku is done when every square matches the solution", () => {
    const { sol, puz } = S.generate(40, rng(6))
    const st = P.create(puz, sol, ["a"])
    puz.forEach((v, i) => { if (!v) P.fill(st, "a", i, sol[i]) })
    assert.equal(P.done(st), true)
    assert.equal(P.publicView(st).done, true)
})

test("quiz answer mode: first right answer gets the bonus", () => {
    const st = Q.create(["a", "b", "c"], "answer", 3, rng(2))
    const right = Q.current(st).a
    const wrong = (right + 1) % 4
    Q.answer(st, "b", right)
    Q.answer(st, "a", wrong)
    Q.answer(st, "c", right)
    const r = Q.reveal(st)
    assert.equal(r.gain.b, 15)
    assert.equal(r.gain.c, 10)
    assert.equal(r.gain.a, undefined)
    assert.equal(st.scores.b, 15)
    assert.equal(Q.answer(st, "a", right).ok, false, "after reveal nothing more is taken")
})

test("quiz buzz mode: only the first buzzer may answer, a wrong answer costs five", () => {
    const st = Q.create(["a", "b"], "buzz", 2, rng(3))
    assert.equal(Q.buzz(st, "a").ok, true)
    assert.equal(Q.buzz(st, "b").ok, false)
    assert.equal(Q.answer(st, "b", 0).ok, false)
    const wrong = (Q.current(st).a + 1) % 4
    Q.answer(st, "a", wrong)
    const r = Q.reveal(st)
    assert.equal(r.gain.a, -5)
    Q.next(st)
    assert.equal(st.n, 1)
    assert.equal(st.phase, "asking")
})

test("quiz ends after the last question and standings are sorted", () => {
    const st = Q.create(["a", "b"], "answer", 2, rng(9))
    for (let k = 0; k < 2; k++) {
        Q.answer(st, "b", Q.current(st).a)
        Q.reveal(st)
        Q.next(st)
    }
    assert.equal(st.over, true)
    assert.equal(Q.standings(st)[0].id, "b")
    assert.equal(Q.publicView(st).question, null)
})

test("every bank question has four options and a valid answer index", () => {
    Q.BANK.forEach(q => {
        assert.equal(q.opts.length, 4)
        assert.ok(q.a >= 0 && q.a < 4)
        assert.equal(new Set(q.opts).size, 4)
    })
})
