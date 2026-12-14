const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), path = require('path')
const src = fs.readFileSync(path.join(__dirname, '../rmshell/qml/HabitsLib.js'), 'utf8').replace('.pragma library', '')
const H = new Function(src + '; return { DEFAULTS, MAX, clean, parseList, add, remove, move, rename, doneCount }')()

test('parseList falls back to the defaults', () => {
  assert.deepStrictEqual(H.parseList(''), H.DEFAULTS)
  assert.deepStrictEqual(H.parseList('nonsense'), H.DEFAULTS)
  assert.deepStrictEqual(H.parseList('["A"," a ","B","", "C|D"]'), ['A', 'B', 'C D'])
})
test('add rejects empty, duplicate and over the limit', () => {
  const l = ['Water']
  assert.deepStrictEqual(H.add(l, '  Stretch '), ['Water', 'Stretch'])
  assert.strictEqual(H.add(l, 'water'), null)
  assert.strictEqual(H.add(l, '   '), null)
  assert.strictEqual(H.add(new Array(H.MAX).fill(0).map((_, i) => 'h' + i), 'x'), null)
})
test('move and remove', () => {
  assert.deepStrictEqual(H.move(['a', 'b', 'c'], 2, -1), ['a', 'c', 'b'])
  assert.deepStrictEqual(H.move(['a', 'b'], 0, -1), ['a', 'b'])
  assert.deepStrictEqual(H.remove(['a', 'b', 'c'], 1), ['a', 'c'])
})
test('rename keeps the history', () => {
  const done = { '2026-12-01|Read': true, '2026-12-02|Read': true, '2026-12-01|Water': true }
  const r = H.rename(['Water', 'Read'], done, 1, 'Read a book')
  assert.deepStrictEqual(r.list, ['Water', 'Read a book'])
  assert.deepStrictEqual(Object.keys(r.done).sort(), ['2026-12-01|Read a book', '2026-12-01|Water', '2026-12-02|Read a book'])
  assert.strictEqual(H.rename(['Water', 'Read'], done, 1, 'water'), null)
})

test('doneCount counts only habits still in the list', () => {
  const done = JSON.stringify({ '2026-12-14|Water': true, '2026-12-14|Gone': true, '2026-12-13|Read': true })
  assert.strictEqual(H.doneCount('["Water","Read"]', done, '2026-12-14'), 1)
  assert.strictEqual(H.doneCount('', done, '2026-12-14'), 1)
  assert.strictEqual(H.doneCount('["Water","Gone"]', 'bad', '2026-12-14'), 0)
})
