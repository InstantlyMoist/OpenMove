const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), path = require('path')
const src = fs.readFileSync(path.join(__dirname, '../rmshell/qml/RemindersLib.js'), 'utf8').replace('.pragma library', '')
const R = new Function(src + '; return { parse, add, update, toggle, remove, clearDone, sort, overdue, next, when, line, summary, dayStart, MAX }')()
const day = (y, m, d, h = 0, mi = 0) => new Date(y, m - 1, d, h, mi).getTime()
const NOW = day(2026, 12, 15, 10, 0)
const T = s => s, F = (d, f) => 'D' + d.getDate()

test('parse drops junk and fixes ids', () => {
  assert.deepStrictEqual(R.parse(''), [])
  assert.deepStrictEqual(R.parse('nope'), [])
  const l = R.parse('[{"id":1,"text":" a ","due":5},{"id":1,"text":"b"},{"text":""},7,{"id":3,"text":"c","due":-4,"time":true,"done":true}]')
  assert.deepStrictEqual(l.map(r => r.text), ['a', 'b', 'c'])
  assert.strictEqual(new Set(l.map(r => r.id)).size, 3)
  assert.strictEqual(l[2].due, 0); assert.strictEqual(l[2].time, false); assert.strictEqual(l[2].done, true)
})
test('add, update, toggle, remove, clearDone', () => {
  let l = R.add([], '  Call mum ', day(2026, 12, 16), false)
  assert.strictEqual(l[0].text, 'Call mum'); assert.strictEqual(l[0].done, false)
  assert.strictEqual(R.add(l, '   ', 0), null)
  l = R.add(l, 'Buy gift', 0, true)
  assert.strictEqual(l[1].time, false)               // no date, so no time
  assert.notStrictEqual(l[0].id, l[1].id)
  l = R.toggle(l, l[1].id); assert.strictEqual(l[1].done, true)
  assert.strictEqual(R.clearDone(l).length, 1)
  l = R.update(l, l[0].id, 'Call dad', 0, false); assert.strictEqual(l[0].text, 'Call dad'); assert.strictEqual(l[0].due, 0)
  assert.strictEqual(R.update(l, l[0].id, ' ', 0, false), null)
  assert.strictEqual(R.remove(l, l[0].id).length, 1)
})
test('sort: dated soonest first, then undated, then done', () => {
  const l = [
    { id: 1, text: 'undated', due: 0, time: false, done: false },
    { id: 2, text: 'done', due: day(2026, 12, 10), time: false, done: true },
    { id: 3, text: 'later', due: day(2026, 12, 20), time: false, done: false },
    { id: 4, text: 'late', due: day(2026, 12, 14), time: false, done: false },
    { id: 5, text: 'today pm', due: day(2026, 12, 15, 18), time: true, done: false },
    { id: 6, text: 'today am', due: day(2026, 12, 15, 8), time: true, done: false } ]
  assert.deepStrictEqual(R.sort(l).map(r => r.text), ['late', 'today am', 'today pm', 'later', 'undated', 'done'])
})
test('overdue honours the time of day', () => {
  assert.strictEqual(R.overdue({ due: day(2026, 12, 15), time: false, done: false }, NOW), false)
  assert.strictEqual(R.overdue({ due: day(2026, 12, 14), time: false, done: false }, NOW), true)
  assert.strictEqual(R.overdue({ due: day(2026, 12, 15, 9), time: true, done: false }, NOW), true)
  assert.strictEqual(R.overdue({ due: day(2026, 12, 15, 11), time: true, done: false }, NOW), false)
  assert.strictEqual(R.overdue({ due: day(2026, 12, 1), time: false, done: true }, NOW), false)
})
test('when and line', () => {
  const r = (due, time) => ({ text: 'x', due, time, done: false })
  assert.strictEqual(R.when(r(0, false), NOW, T, F), '')
  assert.strictEqual(R.when(r(day(2026, 12, 15), false), NOW, T, F), 'today')
  assert.strictEqual(R.when(r(day(2026, 12, 15, 14, 5), true), NOW, T, F), 'today 14:05')
  assert.strictEqual(R.when(r(day(2026, 12, 16, 9), true), NOW, T, F), 'tomorrow 09:00')
  assert.strictEqual(R.when(r(day(2026, 12, 18), false), NOW, T, F), 'D18')
  assert.strictEqual(R.when(r(day(2026, 12, 13), false), NOW, T, F), 'overdue')
  assert.strictEqual(R.when(r(day(2026, 12, 15, 9), true), NOW, T, F), 'today 09:00')
  assert.strictEqual(R.line({ text: 'Call mum', due: day(2026, 12, 15, 14), time: true, done: false }, NOW, T, F), 'Call mum  ·  today 14:00')
})
test('next gives the first open ones, dated first', () => {
  const txt = JSON.stringify([{ id: 1, text: 'a', due: 0 }, { id: 2, text: 'b', due: day(2026, 12, 20) }, { id: 3, text: 'c', due: 0, done: true }, { id: 4, text: 'd', due: day(2026, 12, 16) }])
  assert.deepStrictEqual(R.next(txt, NOW, 2).map(r => r.text), ['d', 'b'])
  assert.deepStrictEqual(R.next('', NOW, 3), [])
  assert.strictEqual(R.summary(R.next(txt, NOW, 2), NOW, T, F), 'd (tomorrow), b (D20)')
})
