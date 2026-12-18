.pragma library
// Choosing several sets of "My cards" at once. The chosen sets are kept in one string, the same kind of value the
// Flashcards page uses for its current set: "*" = all cards, "" = the default set, "s3" = one set, and
// "+s1,~,s3" = several sets ("~" stands for the default set, which has the empty id).
function isMulti(cs) { return typeof cs === "string" && cs.charAt(0) === "+" }
function encode(ids) {
    var seen = {}, out = []
    ;(ids || []).forEach(function (id) { var k = id || "~"; if (!seen[k]) { seen[k] = true; out.push(k) } })
    return out.length ? "+" + out.join(",") : ""
}
function decode(cs) {
    if (!isMulti(cs)) return []
    return cs.slice(1).split(",").filter(function (x) { return x !== "" }).map(function (x) { return x === "~" ? "" : x })
}
function toggle(ids, id) {
    var i = ids.indexOf(id)
    if (i >= 0) return ids.filter(function (x) { return x !== id })
    return ids.concat([id])
}
// keeps only sets that still exist (validIds includes "" for the default set)
function clean(ids, validIds) { return ids.filter(function (id) { return validIds.indexOf(id) >= 0 }) }
// one chosen set is just that set; none is the default set
function normalizeChoice(ids) { return ids.length === 0 ? "" : ids.length === 1 ? ids[0] : encode(ids) }
// the cards of the current choice: "*" all, a set id, or the union of several sets (the order of `custom` is kept)
function cardsIn(custom, cs) {
    if (cs === "*") return custom
    var ids = isMulti(cs) ? decode(cs) : [cs || ""]
    return custom.filter(function (c) { return ids.indexOf(c.s || "") >= 0 })
}
function count(custom, cs) { return cardsIn(custom, cs).length }
// what is saved between sessions (null when the current choice is not a multi choice)
function saveSel(cs) { return JSON.stringify({ ids: isMulti(cs) ? decode(cs) : [] }) }
function loadSel(raw, validIds) {
    var o; try { o = JSON.parse(raw || "{}") } catch (e) { o = {} }
    var ids = clean(Array.isArray(o && o.ids) ? o.ids.map(String) : [], validIds || [])
    return ids.length > 1 ? encode(ids) : ""
}
if (typeof module !== "undefined") module.exports = { isMulti: isMulti, encode: encode, decode: decode, toggle: toggle, clean: clean, normalizeChoice: normalizeChoice, cardsIn: cardsIn, count: count, saveSel: saveSel, loadSel: loadSel }
