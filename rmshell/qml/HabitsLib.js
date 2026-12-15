.pragma library
// Habits: the list lives in data/habits_list.json (names, in order); the check history in data/habits.json
// ("yyyy-MM-dd|name" -> true). Renaming moves a habit's history to the new name.
var DEFAULTS = ["Water", "Move", "Read", "Outside", "No phone in bed", "Sleep by 23:30", "Journal"]
var MAX = 12
function clean(s) { return String(s || "").replace(/\|/g, " ").replace(/\s+/g, " ").trim().slice(0, 30) }
function parseList(txt) {                    // saved list, or the defaults when nothing valid was saved
    try {
        var a = JSON.parse(txt || "null")
        if (!Array.isArray(a)) return DEFAULTS.slice()
        var out = []
        for (var i = 0; i < a.length; i++) { var n = clean(a[i]); if (n && !has(out, n, -1)) out.push(n) }
        return out.slice(0, MAX)
    } catch (e) { return DEFAULTS.slice() }
}
function has(list, name, except) {           // name already used (ignoring case), apart from index `except`
    var l = name.toLowerCase()
    for (var i = 0; i < list.length; i++) if (i !== except && list[i].toLowerCase() === l) return true
    return false
}
function add(list, name) {                   // new list, or null when the name is empty, taken or the list is full
    var n = clean(name)
    if (!n || list.length >= MAX || has(list, n, -1)) return null
    return list.concat([n])
}
function remove(list, i) { var l = list.slice(); l.splice(i, 1); return l }
function move(list, i, d) {
    var j = i + d
    if (i < 0 || i >= list.length || j < 0 || j >= list.length) return list
    var l = list.slice(); var x = l[i]; l[i] = l[j]; l[j] = x; return l
}
function rename(list, done, i, name) {       // { list, done } with the history moved, or null when the name is empty or taken
    var n = clean(name), old = list[i]
    if (!n || old === undefined || has(list, n, i)) return null
    if (n === old) return { list: list, done: done }
    var l = list.slice(); l[i] = n
    var d = {}, suffix = "|" + old
    for (var k in done) {
        if (k.length > suffix.length && k.slice(-suffix.length) === suffix) d[k.slice(0, k.length - suffix.length) + "|" + n] = done[k]
        else d[k] = done[k]
    }
    return { list: l, done: d }
}
function doneCount(listTxt, doneTxt, day) {   // habits checked on day, counting only habits still in the list
    var l = parseList(listTxt), n = 0, d
    try { d = JSON.parse(doneTxt || "{}") } catch (e) { return 0 }
    for (var i = 0; i < l.length; i++) if (d[day + "|" + l[i]]) n++
    return n
}
