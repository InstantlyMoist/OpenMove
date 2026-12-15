const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), path = require('path')
const src = fs.readFileSync(path.join(__dirname, '../rmshell/qml/ShoppingLib.js'), 'utf8').replace('.pragma library', '')
const S = new Function(src + '; return { parseOwn, merge, items, add, remove, restore, clean }')()
const base = ['Milk', 'Bread', 'Eggs']

test('parseOwn tolerates junk', () => {
  assert.deepStrictEqual(S.parseOwn(''), { extra: [], hidden: [] })
  assert.deepStrictEqual(S.parseOwn('nonsense'), { extra: [], hidden: [] })
  assert.deepStrictEqual(S.parseOwn('{"extra":[" Jam ","jam","", 5],"hidden":"x"}'), { extra: ['Jam', '5'], hidden: [] })
})
test('merge keeps phone-added items for good', () => {
  const r = S.merge({ extra: [], hidden: [] }, base, ['Milk', 'Dog food', 'dog food'])
  assert.deepStrictEqual(r.own.extra, ['Dog food'])
  assert.strictEqual(r.changed, true)
  assert.strictEqual(S.merge(r.own, base, ['Dog food']).changed, false)
})
test('merge drops extra names that are standard items', () => {
  const r = S.merge({ extra: ['milk', 'Jam'], hidden: [] }, base, [])
  assert.deepStrictEqual(r.own.extra, ['Jam'])
  assert.strictEqual(r.changed, true)
})
test('items = standard minus hidden, plus extra', () => {
  assert.deepStrictEqual(S.items(base, { extra: ['Jam'], hidden: ['Bread'] }), ['Milk', 'Eggs', 'Jam'])
})
test('add trims, ignores duplicates and empties, and brings a hidden item back', () => {
  const own = { extra: ['Jam'], hidden: ['Bread'] }
  assert.deepStrictEqual(S.add(own, base, '  Honey  ').own.extra, ['Jam', 'Honey'])
  assert.strictEqual(S.add(own, base, 'jam'), null)
  assert.strictEqual(S.add(own, base, '   '), null)
  assert.strictEqual(S.add(own, base, 'milk'), null)
  const back = S.add(own, base, 'bread')
  assert.deepStrictEqual(back.own.hidden, [])
  assert.strictEqual(back.name, 'Bread')
  assert.strictEqual(S.add(own, base, 'Brood', n => (n === 'Milk' ? 'Melk' : n === 'Bread' ? 'Brood' : n)).name, 'Bread')
  assert.strictEqual(S.add(own, base, 'x'.repeat(100)).name.length, 60)
})
test('remove hides standard items and deletes custom ones; restore clears hidden', () => {
  let o = S.remove({ extra: ['Jam'], hidden: [] }, base, 'Milk')
  assert.deepStrictEqual(o, { extra: ['Jam'], hidden: ['Milk'] })
  o = S.remove(o, base, 'Milk'); assert.deepStrictEqual(o.hidden, ['Milk'])
  o = S.remove(o, base, 'jam'); assert.deepStrictEqual(o.extra, [])
  assert.deepStrictEqual(S.restore(o), { extra: [], hidden: [] })
})
