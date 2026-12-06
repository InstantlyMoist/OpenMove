.pragma library
// Pig: dice rolling outcome and the bot's hold rule.
// mode 1 = classic single die; mode 2 = two dice ("pig out" on double ones).

function rollDice(n) {
    var a = [];
    for (var i = 0; i < n; i++) a.push(1 + Math.floor(Math.random() * 6));
    return a;
}

// {kind: "add", add: n} keeps the turn going, {kind: "turn"} loses the turn total,
// {kind: "out"} loses the whole score as well (two dice showing double ones).
function judge(vals) {
    if (vals.length === 1) return vals[0] === 1 ? { kind: "turn" } : { kind: "add", add: vals[0] };
    var ones = 0, sum = 0;
    for (var i = 0; i < vals.length; i++) { if (vals[i] === 1) ones++; sum += vals[i]; }
    if (ones === 2) return { kind: "out" };
    if (ones === 1) return { kind: "turn" };
    return { kind: "add", add: sum };
}

// Bot holds when its turn total reaches the target. It plays safer when ahead,
// and holds earlier when it can finish the game this turn.
function botHold(turn, bot, human, mode) {
    var base = mode === 1 ? 20 : 25;
    var target = human > bot + 15 ? base + 10 : base;
    var goal = 100 - bot;
    return turn >= Math.min(target, goal);
}
