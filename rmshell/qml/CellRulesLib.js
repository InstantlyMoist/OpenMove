.pragma library
// Cell Rules: elementary cellular automata (Wolfram numbering).
// A row is an array of 0/1 cells. The new value of a cell depends on its left, centre and right neighbours:
// the neighbourhood (l, c, r) is read as the 3-bit number l*4 + c*2 + r, and bit n of the rule number
// gives the new state. Cells beyond the edges count as 0.

function nextRow(row, rule) {
    var out = [], w = row.length;
    for (var x = 0; x < w; x++) {
        var l = x > 0 ? row[x - 1] : 0, c = row[x], r = x < w - 1 ? row[x + 1] : 0;
        out.push((rule >> (l * 4 + c * 2 + r)) & 1);
    }
    return out;
}

// Rows generated from `first` (inclusive) for `count` rows.
function generate(first, rule, count) {
    var rows = [first], cur = first;
    for (var i = 1; i < count; i++) { cur = nextRow(cur, rule); rows.push(cur); }
    return rows;
}

// Rule number as an 8-character binary string, most significant bit (neighbourhood 111) first.
function bits(rule) {
    var s = "";
    for (var i = 7; i >= 0; i--) s += (rule >> i) & 1;
    return s;
}
