.pragma library
// Sleep screen pictures (home.sleepScreen "picture" / "pictures"). The list comes from web.pictures:
// file names in <RMSHELL_HOME>/pictures, newest first.

// The picture to show. "picture": the chosen one (home.sleepPicture), or the newest if that one is gone.
// "pictures": the one after the last one shown (a different picture each time, round and round).
function choose(mode, list, chosen, last) {
    if (!list || !list.length) return ""
    if (mode === "pictures") return next(list, last)
    return list.indexOf(chosen) >= 0 ? chosen : list[0]
}

function next(list, last) {
    if (!list || !list.length) return ""
    var i = list.indexOf(last)
    return list[(i + 1) % list.length]          // not found (-1) starts at the first
}

// Pages for the picker in Settings: how many, and the names on page pg (clamped to the last page).
function pageCount(n, per) { return Math.max(1, Math.ceil(n / per)) }
function pageOf(list, pg, per) {
    var p = Math.max(0, Math.min(pg, pageCount(list.length, per) - 1))
    return list.slice(p * per, (p + 1) * per)
}

if (typeof module !== "undefined") module.exports = { choose: choose, next: next, pageCount: pageCount, pageOf: pageOf }
