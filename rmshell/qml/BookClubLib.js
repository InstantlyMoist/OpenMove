.pragma library
// "Read together" for the Books reader: pure helpers for the page-sync messages sent over LanLink.
// The host tablet sends {type: "page", title, pg, pages} on every page turn; friends who have the same
// book (matched by title) and the same number of pages jump to that page. No Qt or root references.

var GAME = "readalong";

// Friends' games that are reading this book, from LanLink's peer list ([{name, host, port, info}]).
function peersFor(peers, title) {
    var out = [];
    for (var i = 0; i < (peers || []).length; i++) {
        var p = peers[i];
        if (p && p.info === title && title) out.push({ name: p.name || "Reader", host: p.host, port: p.port });
    }
    return out;
}

function pageMessage(title, pg, pages) {
    return { type: "page", title: String(title || ""), pg: pg, pages: pages };
}

// The page a friend should show for a message, or -1 when the message does not apply to this book.
function followTarget(msg, title, pages) {
    if (!msg || msg.type !== "page" || !title || msg.title !== title) return -1;
    if (msg.pages !== pages) return -1;                  // a different edition: pagination would not match
    var pg = Math.floor(Number(msg.pg));
    if (!isFinite(pg) || pg < 0 || pg >= pages) return -1;
    return pg;
}

// The library entry for a title (or null).
function findByTitle(lib, title) {
    for (var i = 0; i < (lib || []).length; i++) if (lib[i].title === title) return lib[i];
    return null;
}

if (typeof module !== "undefined") module.exports = { GAME: GAME, peersFor: peersFor, pageMessage: pageMessage,
    followTarget: followTarget, findByTitle: findByTitle };
