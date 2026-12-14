.pragma library
// Shared helpers for the card solitaires Scorpion, Calculation, Beleaguered Castle and Streets & Alleys: the time text
// and the record. (Card helpers and the move search live in Stuck.js, the deck in Cards.js.)
function fmtTime(sec) { var m = Math.floor(sec / 60), s = sec % 60; return m + ":" + (s < 10 ? "0" : "") + s }

// The record: games started, games won, best time (seconds, 0 = none yet).
function newRec() { return { played: 0, won: 0, best: 0 } }
function validRec(o) {
    return !!o && Number.isInteger(o.played) && Number.isInteger(o.won) && Number.isInteger(o.best) &&
           o.played >= 0 && o.won >= 0 && o.won <= o.played && o.best >= 0
}
function recStarted(rec) { return { played: rec.played + 1, won: rec.won, best: rec.best } }
function recWon(rec, secs) { return { played: rec.played, won: rec.won + 1, best: rec.best && rec.best <= secs ? rec.best : secs } }

if (typeof module !== "undefined") module.exports = { fmtTime: fmtTime, newRec: newRec, validRec: validRec, recStarted: recStarted, recWon: recWon }
