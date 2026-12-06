.pragma library
// Liar's Dice helpers: bid rules, probability model and the bot's decision.
// A bid is {q: quantity, f: face (1-6), by: player}. Ones are not wild.

function choose(n, k) {
    if (k < 0 || k > n) return 0;
    var r = 1;
    for (var i = 1; i <= k; i++) r = r * (n - k + i) / i;
    return r;
}

// P(at least k successes out of n trials, each with probability p)
function atLeast(n, p, k) {
    if (k <= 0) return 1;
    if (k > n) return 0;
    var s = 0;
    for (var i = k; i <= n; i++) s += choose(n, i) * Math.pow(p, i) * Math.pow(1 - p, n - i);
    return Math.min(1, s);
}

function countFace(dice, f) {
    var c = 0;
    for (var i = 0; i < dice.length; i++) if (dice[i] === f) c++;
    return c;
}

// Probability that "at least q dice show f" is true, from one player's view:
// they can see `mine`; the other total - mine.length dice are unknown and each shows f with probability 1/6.
function pTrue(q, f, mine, total) {
    return atLeast(total - mine.length, 1 / 6, q - countFace(mine, f));
}

// Is bid (q, f) a legal raise over `bid` (null when opening)?
function legal(q, f, bid) {
    if (q < 1 || f < 1 || f > 6) return false;
    if (!bid) return true;
    return q > bid.q || (q === bid.q && f > bid.f);
}

// Smallest legal quantity for face f over `bid`
function minQty(f, bid) {
    if (!bid) return 1;
    return f > bid.f ? bid.q : bid.q + 1;
}

// Bot decision. rnd is a random number in [0, 1) that makes bots a little less predictable.
// Returns {act: "bid", q, f} or {act: "liar"} (liar is only returned when a bid exists).
function decide(bid, mine, total, rnd) {
    var cnt = [0, 0, 0, 0, 0, 0, 0], f, i;
    for (i = 0; i < mine.length; i++) cnt[mine[i]]++;
    var unknown = total - mine.length;
    if (!bid) {
        var bestF = 1;
        for (f = 1; f <= 6; f++) {
            var tie = rnd < 0.5 ? f : 7 - f;   // break ties towards a random end of the face range
            var bestTie = rnd < 0.5 ? bestF : 7 - bestF;
            if (cnt[f] > cnt[bestF] || (cnt[f] === cnt[bestF] && tie > bestTie)) bestF = f;
        }
        var q = Math.round(cnt[bestF] + unknown / 6);
        return { act: "bid", q: Math.max(1, Math.min(total, q)), f: bestF };
    }
    var pc = pTrue(bid.q, bid.f, mine, total);
    var best = null;
    for (f = 1; f <= 6; f++) {
        var qq = minQty(f, bid);
        if (qq > total) continue;
        var p = pTrue(qq, f, mine, total);
        if (!best || p > best.p) best = { q: qq, f: f, p: p };
    }
    var threshold = 0.25 + 0.1 * rnd;  // doubt the bid when it is less likely than this
    if (pc < threshold) return { act: "liar" };
    if (best && (best.p >= 0.4 || pc >= 0.5)) return { act: "bid", q: best.q, f: best.f };
    return { act: "liar" };
}

// Result of a challenge: how many dice showed the bid face and who lost a die.
// allDice: array of every player's dice. Returns {actual, bidderRight}.
function reveal(allDice, bid) {
    var actual = 0;
    for (var p = 0; p < allDice.length; p++) actual += countFace(allDice[p], bid.f);
    return { actual: actual, bidderRight: actual >= bid.q };
}

// Next player index after p who still has dice, or -1
function nextAlive(dice, p) {
    for (var k = 1; k <= dice.length; k++) {
        var j = (p + k) % dice.length;
        if (dice[j].length > 0) return j;
    }
    return -1;
}
