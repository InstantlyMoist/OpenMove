.pragma library
// International Morse code helpers. Codes use "." (dot) and "-" (dash).
var TABLE = {
    "A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.", "G": "--.", "H": "....",
    "I": "..", "J": ".---", "K": "-.-", "L": ".-..", "M": "--", "N": "-.", "O": "---", "P": ".--.",
    "Q": "--.-", "R": ".-.", "S": "...", "T": "-", "U": "..-", "V": "...-", "W": ".--", "X": "-..-",
    "Y": "-.--", "Z": "--..",
    "0": "-----", "1": ".----", "2": "..---", "3": "...--", "4": "....-", "5": ".....",
    "6": "-....", "7": "--...", "8": "---..", "9": "----."
};
var LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("");
var DIGITS = "0123456789".split("");

function codeOf(ch) { return TABLE[String(ch).toUpperCase()] || null; }

function charOf(code) {
    for (var k in TABLE) if (TABLE[k] === code) return k;
    return null;
}

// "SOS hi" -> "... --- ...  / .... .."  (letters separated by one space, words by " / ")
function encodeText(text) {
    var words = String(text).toUpperCase().split(/\s+/), out = [];
    for (var i = 0; i < words.length; i++) {
        if (!words[i]) continue;
        var letters = [];
        for (var j = 0; j < words[i].length; j++) {
            var c = codeOf(words[i].charAt(j));
            if (c) letters.push(c);
        }
        if (letters.length) out.push(letters.join(" "));
    }
    return out.join(" / ");
}

// Inverse of encodeText. Unknown codes become "?". Accepts "." "-" with spaces and "/".
function decode(s) {
    var words = String(s).split("/"), out = [];
    for (var i = 0; i < words.length; i++) {
        var toks = words[i].trim().split(/\s+/), w = "";
        for (var j = 0; j < toks.length; j++) {
            if (!toks[j]) continue;
            w += charOf(toks[j]) || "?";
        }
        if (w) out.push(w);
    }
    return out.join(" ");
}

// Dots and dashes as bullets and dashes for display.
function toSym(s) { return String(s).replace(/\./g, "•").replace(/-/g, "–"); }

// On/off timing events for the front light. unit = duration of one dot in ms.
// dot = 1 unit on, dash = 3 units on, gap inside letter = 1, between letters = 3, between words = 7.
function signal(text, unit) {
    var code = encodeText(text), out = [];
    if (!code) return out;
    var words = code.split(" / ");
    for (var wi = 0; wi < words.length; wi++) {
        var letters = words[wi].split(" ");
        for (var li = 0; li < letters.length; li++) {
            var sym = letters[li];
            for (var si = 0; si < sym.length; si++) {
                out.push({ on: true, ms: sym.charAt(si) === "." ? unit : 3 * unit });
                if (si < sym.length - 1) out.push({ on: false, ms: unit });
            }
            if (li < letters.length - 1) out.push({ on: false, ms: 3 * unit });
        }
        if (wi < words.length - 1) out.push({ on: false, ms: 7 * unit });
    }
    return out;
}

// Quiz question from a pool of characters. rnd() returns a number in [0, 1).
function makeQuestion(pool, rnd) {
    var ch = pool[Math.floor(rnd() * pool.length)];
    var opts = [ch], guard = 0;
    while (opts.length < 4 && guard++ < 200) {
        var c = pool[Math.floor(rnd() * pool.length)];
        if (opts.indexOf(c) < 0) opts.push(c);
    }
    for (var p = 0; opts.length < 4 && p < pool.length; p++) if (opts.indexOf(pool[p]) < 0) opts.push(pool[p]);
    // Fisher-Yates shuffle
    for (var i = opts.length - 1; i > 0; i--) {
        var j = Math.floor(rnd() * (i + 1)), t = opts[i];
        opts[i] = opts[j]; opts[j] = t;
    }
    return { ch: ch, code: codeOf(ch), opts: opts };
}
