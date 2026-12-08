.pragma library
// Offline dictionary lookup for the Books reader. Pure logic: the data lives in dict/<xy>.json (built by
// scripts/build-dictionary.sh from WordNet 3.1). Each file maps a headword to its senses
// [[part of speech, definition, [examples]], ...], or to a base form for irregular inflections ("ran": "run").

var POS_NAMES = { n: "noun", v: "verb", adj: "adjective", adv: "adverb" };

// Word as typed or tapped: lower case, letters, apostrophes and hyphens only, edges trimmed.
function normalize(w) {
    return String(w || "").toLowerCase().replace(/’/g, "'").replace(/^[^a-z]+|[^a-z]+$/g, "")
        .replace(/[^a-z'\- ]/g, "");
}

// Shard file name for a headword: the first two letters, anything else becomes "_" (same rule as the build).
function shardOf(w) {
    return (String(w).slice(0, 2) + "__").slice(0, 2).replace(/[^a-z]/g, "_");
}

function doubled(stem) {
    // "runn" -> "run": a doubled final consonant from adding -ing, -ed, -er, -est
    return /([b-df-hj-np-tv-z])\1$/.test(stem) ? stem.slice(0, -1) : null;
}

// Possible headwords for an inflected form, most likely first. Irregular forms are resolved by the
// dictionary itself (redirect entries); these are the regular rules.
function candidates(word) {
    var w = normalize(word), out = [];
    function add(c) { if (c && c.length > 1 && out.indexOf(c) < 0) out.push(c) }
    add(w);
    if (w.length < 4) return out;
    if (/ies$/.test(w)) add(w.slice(0, -3) + "y");
    if (/es$/.test(w)) add(w.slice(0, -2));
    if (/s$/.test(w) && !/ss$/.test(w)) add(w.slice(0, -1));
    if (/ied$/.test(w)) add(w.slice(0, -3) + "y");
    if (/ed$/.test(w)) {
        var s = w.slice(0, -2);
        add(s); add(s + "e"); add(doubled(s));
        add(w.slice(0, -1));       // "liked" -> "like"
    }
    if (/ing$/.test(w)) {
        var g = w.slice(0, -3);
        add(g); add(g + "e"); add(doubled(g));
    }
    if (/iest$/.test(w)) add(w.slice(0, -4) + "y");
    if (/ier$/.test(w)) add(w.slice(0, -3) + "y");
    if (/est$/.test(w)) { var e = w.slice(0, -3); add(e); add(e + "e"); add(doubled(e)) }
    if (/er$/.test(w)) { var r = w.slice(0, -2); add(r); add(r + "e"); add(doubled(r)) }
    return out;
}

// Look a word up. get(headword) returns the shard entry for that headword (or undefined); the caller
// loads the shards named by shardsFor() first. Returns { word, senses, via } or null.
function lookup(word, get) {
    var w = normalize(word), cs = candidates(w);
    for (var i = 0; i < cs.length; i++) {
        var e = get(cs[i]);
        if (typeof e === "string") {
            var base = get(e);
            if (Array.isArray(base) && base.length) return { word: e, senses: base, via: cs[i] };
        } else if (Array.isArray(e) && e.length) return { word: cs[i], senses: e, via: cs[i] };
    }
    return null;
}

// Shard names that lookup(word) may need.
function shardsFor(word) {
    var cs = candidates(word), out = [];
    for (var i = 0; i < cs.length; i++) { var s = shardOf(cs[i]); if (out.indexOf(s) < 0) out.push(s) }
    return out;
}

function posName(code) { return POS_NAMES[code] || code }

// Senses in pages (for "More"): page is 0-based.
function senseCount(senses) { return senses ? senses.length : 0 }
function sensePage(senses, page, perPage) {
    var n = perPage || 2, a = (page || 0) * n;
    return (senses || []).slice(a, a + n).map(function (s, i) { return { n: a + i + 1, pos: posName(s[0]), def: s[1], ex: s[2] && s[2].length ? s[2][0] : "" } });
}
function pageCount(senses, perPage) { return Math.max(1, Math.ceil(senseCount(senses) / (perPage || 2))) }

// Short card text: the first definition, with the part of speech.
function headline(senses) {
    if (!senses || !senses.length) return "";
    return posName(senses[0][0]) + ": " + senses[0][1];
}

// Text for a flashcard back: the first definition, trimmed to a readable length.
function flashBack(senses) {
    if (!senses || !senses.length) return "";
    var d = senses[0][1];
    return d.length > 160 ? d.slice(0, 157).replace(/\s+\S*$/, "") + "…" : d;
}

// Word under a character index in a text, or "" when the index is on punctuation or spaces.
function wordAt(text, index) {
    var t = String(text || ""), i = Math.max(0, Math.min(index, t.length - 1));
    var isW = function (c) { return /[A-Za-z'’\-]/.test(c) };
    if (!t.length || !isW(t.charAt(i))) {
        if (i > 0 && isW(t.charAt(i - 1))) i = i - 1; else return "";
    }
    var a = i, b = i;
    while (a > 0 && isW(t.charAt(a - 1))) a--;
    while (b < t.length - 1 && isW(t.charAt(b + 1))) b++;
    return normalize(t.slice(a, b + 1));
}

if (typeof module !== "undefined") module.exports = { normalize: normalize, shardOf: shardOf, candidates: candidates,
    lookup: lookup, shardsFor: shardsFor, posName: posName, sensePage: sensePage, pageCount: pageCount,
    senseCount: senseCount, headline: headline, flashBack: flashBack, wordAt: wordAt };
