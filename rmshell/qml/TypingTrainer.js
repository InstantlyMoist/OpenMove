.pragma library
// Typing trainer helpers: practice passages, speed and accuracy maths, and target markup.
// Passages use only letters, spaces, commas and periods so every key is on the on-screen keyboard.
var PASSAGES = [
"The morning light crept over the hills and touched the quiet village. Smoke rose from a few chimneys, and somewhere a dog barked twice, then stopped.",
"Good habits are built one small choice at a time. Practice a little every day, keep notes on what went well, and be patient with the slow weeks.",
"A river never hurries, yet it always reaches the sea. Water finds the lowest path, cuts through stone, and carries leaves and sand along the way.",
"Please remember to bring the blue folder, the spare charger, and a bottle of water. The meeting starts at nine, so plan to arrive a few minutes early.",
"Libraries hold more than books. They offer quiet rooms, free computers, maps of old towns, and librarians who love helping people find exactly what they need.",
"When the storm passed, the garden looked washed and bright. Puddles reflected the sky, snails crossed the path, and the air smelled of wet earth.",
"Every craft has its own patience. A potter waits for clay to dry, a carpenter measures twice before cutting, and a writer rewrites a sentence until it sings.",
"The train left the station just as the rain began. Inside, passengers opened newspapers, shared sandwiches, and watched the fields slide past the window.",
"Cooking is simple once you know a few basics. Heat the pan, add a little oil, season with salt early, and taste as you go until the flavour feels right.",
"Stars are older than the planets that circle them. On a clear night, far from city lights, the sky shows thousands of them, each one a distant sun.",
"Walking slowly through the market, she noticed bowls of red peppers, baskets of plums, and a man selling honey from small glass jars with handwritten labels.",
"A good story begins with a question. Who wants something, what stands in the way, and why does it matter. Answer those, and the reader will keep turning pages."
]

// French passages (original text). Accents are typed without them, see fold().
var PASSAGES_FR = [
"La lumière du matin glissa sur les collines et toucha le village endormi. De la fumée montait de quelques cheminées, et quelque part un chien aboya deux fois, puis se tut.",
"Les bonnes habitudes se construisent une petite décision après l'autre. Exercez-vous un peu chaque jour, notez ce qui a bien marché et soyez patient pendant les semaines lentes.",
"Une rivière ne se presse jamais, pourtant elle finit toujours par atteindre la mer. L'eau cherche la pente la plus douce, traverse la pierre et emporte des feuilles et du sable.",
"N'oubliez pas d'apporter le dossier bleu, le chargeur de secours et une bouteille d'eau. La réunion commence à neuf heures, alors prévoyez d'arriver quelques minutes à l'avance.",
"Les bibliothèques abritent bien plus que des livres. On y trouve des salles calmes, des ordinateurs gratuits, des cartes de vieilles villes et des bibliothécaires heureux de vous aider.",
"Quand l'orage fut passé, le jardin parut lavé et lumineux. Les flaques reflétaient le ciel, des escargots traversaient l'allée et l'air sentait la terre mouillée.",
"Chaque métier a sa propre patience. Le potier attend que l'argile sèche, le menuisier mesure deux fois avant de couper, et l'écrivain réécrit une phrase jusqu'à ce qu'elle chante.",
"Le train quitta la gare au moment où la pluie commençait. À l'intérieur, les voyageurs ouvraient leur journal, partageaient des sandwichs et regardaient les champs défiler derrière la vitre."
]

// Words-mode target: n random words from a newline separated list, 3 to 8 letters, joined by spaces.
// Letters with accents are typed without them: the on-screen keyboard has no é or ç. Compares ignoring case and accents.
var FOLD_FROM = "àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ’‘«»“”–—", FOLD_TO = "aaaaaaceeeeiiiinooooouuuuyyoa''\"\"\"\"--"
function fold(c) {
    var l = c.toLowerCase(), i = FOLD_FROM.indexOf(l)
    return i >= 0 ? FOLD_TO[i] : l
}
function same(a, b) { return fold(a) === fold(b) }

var listsCache = {}
// The word list parsed once per list and shared: dict (lookup), arr (words of 3+ letters), pool (3-8 lowercase letters).
// `key` names the list ("en", "fr", "fr-common"), so a language change does not reuse the other language's words.
function wordLists(text, key) {
    var k = key || "", c = listsCache[k]
    if (c) return c
    var dict = {}, arr = [], pool = []
    var lines = (text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var w = lines[i]
        if (!w) continue
        dict[w] = 1
        if (w.length >= 3) arr.push(w)
        w = w.trim()
        if (w.length >= 3 && w.length <= 8 && /^[a-z]+$/.test(w)) pool.push(w)
    }
    var out = { dict: dict, arr: arr, pool: pool }
    if (arr.length) listsCache[k] = out
    return out
}

function wordTarget(pool, n, rnd) {
    if (!pool || !pool.length) return ""
    var out = []
    for (var k = 0; k < n; k++) out.push(pool[Math.floor(rnd() * pool.length)])
    return out.join(" ")
}

// Gross words per minute: five characters count as one word.
function wpm(chars, ms) {
    if (ms <= 0) return 0
    return Math.round((chars / 5) / (ms / 60000))
}

// Percentage of keystrokes that were correct at the moment they were typed.
function accuracy(keys, errs) {
    if (keys <= 0) return 100
    return Math.max(0, Math.round((keys - errs) * 100 / keys))
}

// Rich text for the target: typed-correct in black, typed-wrong in red, cursor underlined, rest grey.
function markup(target, typed) {
    var out = ""
    for (var i = 0; i < target.length; i++) {
        var c = target[i] === " " ? "&nbsp;\u200b" : target[i]   // nbsp keeps the space visible, the zero-width space lets lines wrap
        if (i < typed.length) {
            var ok = same(typed[i], target[i])
            out += ok ? c : "<font color=\"#d4141c\"><u>" + c + "</u></font>"
        } else if (i === typed.length) {
            out += "<font color=\"#1f5fbf\"><u><b>" + c + "</b></u></font>"
        } else {
            out += "<font color=\"#888\">" + c + "</font>"
        }
    }
    return out
}

// Number of wrong characters among the first typed.length positions.
function wrongCount(target, typed) {
    var n = 0
    for (var i = 0; i < typed.length && i < target.length; i++) if (!same(typed[i], target[i])) n++
    return n
}
