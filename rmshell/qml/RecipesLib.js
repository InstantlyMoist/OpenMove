.pragma library
// Logic for the Recipes app: amounts and fractions, cooking timers found in the step text,
// shopping-list names, search, and the schema.org Recipe reader for pages that embed JSON-LD.

var CATEGORIES = ["Dutch classics", "Mains", "Vegetarian", "Soups & salads", "Baking & desserts", "Breakfast & snacks", "My recipes"]
// t: "Dutch classics"
// t: "Mains"
// t: "Vegetarian"
// t: "Soups & salads"
// t: "Baking & desserts"
// t: "Breakfast & snacks"
// t: "My recipes"

var UNI = { "½": 0.5, "¼": 0.25, "¾": 0.75, "⅓": 1 / 3, "⅔": 2 / 3, "⅛": 0.125, "⅜": 0.375, "⅝": 0.625, "⅞": 0.875 }
var NUM = "(?:\\d+\\s+\\d+\\/\\d+|\\d+\\/\\d+|\\d+\\s*[½¼¾⅓⅔⅛⅜⅝⅞]|[½¼¾⅓⅔⅛⅜⅝⅞]|\\d+(?:[.,]\\d+)?)"
var AMOUNT = new RegExp("^\\s*(" + NUM + ")(?:\\s*(?:-|–|to)\\s*(" + NUM + "))?(?=\\s|$|[a-zA-Z])")
var FRACS = [[0.125, "1/8"], [0.25, "1/4"], [1 / 3, "1/3"], [0.5, "1/2"], [2 / 3, "2/3"], [0.75, "3/4"]]

// "1 1/2" "1/2" "1½" "½" "0,5" "2" -> number (NaN when it is not an amount)
function parseNum(s) {
    s = String(s).trim()
    var m = /^(\d+)\s*([½¼¾⅓⅔⅛⅜⅝⅞])$/.exec(s)
    if (m) return +m[1] + UNI[m[2]]
    if (s.length === 1 && UNI[s] !== undefined) return UNI[s]
    m = /^(\d+)\s+(\d+)\/(\d+)$/.exec(s)
    if (m) return +m[1] + (+m[2]) / (+m[3])
    m = /^(\d+)\/(\d+)$/.exec(s)
    if (m) return (+m[1]) / (+m[2])
    return parseFloat(s.replace(",", "."))
}

// Leading amount of an ingredient line: { a, b (range end or null), rest } or null.
function splitAmount(line) {
    var m = AMOUNT.exec(String(line || ""))
    if (!m) return null
    var a = parseNum(m[1])
    if (!isFinite(a)) return null
    var b = m[2] ? parseNum(m[2]) : null
    return { a: a, b: b !== null && isFinite(b) ? b : null, rest: String(line).slice(m[0].length) }
}

// Number to kitchen text: nearest quarter, third or eighth, as a mixed number ("1 1/2", "2/3", "3").
function formatNum(x) {
    if (!isFinite(x) || x <= 0) return "0"
    if (x >= 10) return String(Math.round(x))
    var w = Math.floor(x), f = x - w
    if (f > 0.96) { w += 1; f = 0 }
    if (f < 0.04) return String(w)
    for (var i = 0; i < FRACS.length; i++)
        if (Math.abs(f - FRACS[i][0]) < 0.04) return (w ? w + " " : "") + FRACS[i][1]
    return String(Math.round(x * 10) / 10)
}

// Scale the leading amount of one ingredient line by factor (new servings / old servings).
function scaleLine(line, factor) {
    var p = splitAmount(line)
    if (!p || factor === 1) return line
    var out = formatNum(p.a * factor)
    if (p.b !== null) out += " - " + formatNum(p.b * factor)
    return out + p.rest
}

function scaleFactor(from, to) {
    var f = +from, t = +to
    return f > 0 && t > 0 ? t / f : 1
}

var UNIT_WORDS = /^(g|gr|grams?|kg|ml|cl|dl|l|litres?|liters?|tsp|teaspoons?|tbsp|tablespoons?|cups?|cans?|tins?|cloves?|slices?|pinch(?:es)?|handfuls?|bunch(?:es)?|pieces?|sprigs?|packs?|packets?|bags?|sticks?|cm|large|medium|small|of|jars?|bottles?|sheets?|bars?|blocks?)(?=\s|$)\.?\s*/i

// The plain name of an ingredient, for the shopping list: "400 g tinned chickpeas, drained" -> "Tinned chickpeas".
function shoppingName(line) {
    var p = splitAmount(line), s = p ? p.rest : String(line || "")
    s = s.replace(/\(.*?\)/g, " ").split(",")[0].trim()
    for (var i = 0; i < 3; i++) s = s.replace(/^\s*/, "").replace(UNIT_WORDS, "")
    s = s.trim()
    if (!s) s = String(line || "").replace(/^[\d\s.,\/½¼¾⅓⅔⅛]+/, "").split(",")[0].trim()
    return s ? s.charAt(0).toUpperCase() + s.slice(1) : ""
}

// Durations in a step: "bake 25 minutes" -> [1500]; "1 hour 30 minutes" -> [5400]; "5 to 10 minutes" -> [600].
// Returns seconds, one entry per separate duration in the text.
function parseTimers(text) {
    var t = String(text || "").replace(/half an hour/gi, "30 minutes").replace(/\ban hour\b/gi, "60 minutes")
    var out = [], m
    var phrase = /((?:\d+(?:[.,]\d+)?(?:\s*(?:-|–|to)\s*\d+(?:[.,]\d+)?)?\s*(?:seconds?|secs?|minutes?|mins?|hours?|hrs?|hr)\b(?:\s*(?:and|,)?\s*)?)+)/gi
    while ((m = phrase.exec(t))) {
        var sec = 0, part, pr = /(\d+(?:[.,]\d+)?)(?:\s*(?:-|–|to)\s*(\d+(?:[.,]\d+)?))?\s*(seconds?|secs?|minutes?|mins?|hours?|hrs?|hr)\b/gi
        while ((part = pr.exec(m[1]))) {
            var n = parseFloat((part[2] || part[1]).replace(",", ".")), u = part[3].toLowerCase()
            sec += n * (/^sec/.test(u) ? 1 : /^min/.test(u) ? 60 : 3600)
        }
        if (sec > 0) out.push(Math.round(sec))
    }
    return out
}

// "25 min", "1 h 30 min", "45 s"
function formatDuration(sec) {
    // t: "%1 h %2 min"
    // t: "%1 h"
    // t: "%1 min %2 s"
    // t: "%1 min"
    // t: "%1 s"
    sec = Math.max(0, Math.round(sec || 0))
    var h = Math.floor(sec / 3600), mi = Math.floor(sec % 3600 / 60), s = sec % 60
    if (h) return h + " h" + (mi ? " " + mi + " min" : "")
    if (mi) return mi + " min" + (s ? " " + s + " s" : "")
    return s + " s"
}

// Countdown face: "4:59" or "1:04:59"
function clockText(sec) {
    sec = Math.max(0, Math.ceil(sec || 0))
    var h = Math.floor(sec / 3600), mi = Math.floor(sec % 3600 / 60), s = sec % 60
    var ss = (s < 10 ? "0" : "") + s
    if (h) return h + ":" + (mi < 10 ? "0" : "") + mi + ":" + ss
    return mi + ":" + ss
}

// ISO 8601 duration ("PT1H30M") -> minutes
function isoMinutes(s) {
    var m = /^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?)?$/.exec(String(s || ""))
    if (!m) return 0
    return (+m[1] || 0) * 1440 + (+m[2] || 0) * 60 + (+m[3] || 0)
}

// Text from HTML: tags out, common entities decoded, whitespace collapsed.
function cleanText(s) {
    return String(s == null ? "" : s)
        .replace(/<br\s*\/?>/gi, " ").replace(/<[^>]+>/g, "")
        .replace(/&nbsp;/g, " ").replace(/&#0?39;|&#x27;|&apos;/gi, "'").replace(/&quot;/g, "\"")
        .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&#(\d+);/g, function (_, n) { return String.fromCharCode(+n) })
        .replace(/&amp;/g, "&").replace(/\s+/g, " ").trim()
}

function isRecipeType(t) { return t === "Recipe" || (Array.isArray(t) && t.indexOf("Recipe") >= 0) }

function findRecipe(node, depth) {
    if (!node || typeof node !== "object" || depth > 6) return null
    if (Array.isArray(node)) {
        for (var i = 0; i < node.length; i++) { var r = findRecipe(node[i], depth + 1); if (r) return r }
        return null
    }
    if (isRecipeType(node["@type"])) return node
    if (node["@graph"]) return findRecipe(node["@graph"], depth + 1)
    return null
}

function asList(v) { return Array.isArray(v) ? v : v == null ? [] : [v] }

// Instructions come as plain strings, HowToStep objects, or HowToSection objects holding steps.
function flattenSteps(v, out, depth) {
    if (v == null || depth > 5) return
    if (typeof v === "string") {
        v.split(/\n+/).forEach(function (s) { var c = cleanText(s); if (c) out.push(c) })
        return
    }
    if (Array.isArray(v)) { v.forEach(function (x) { flattenSteps(x, out, depth + 1) }); return }
    if (v.itemListElement) { flattenSteps(v.itemListElement, out, depth + 1); return }
    var t = cleanText(v.text || v.name || "")
    if (t) out.push(t)
}

// Recipe object from the schema.org Recipe node, or null when it has no ingredients or no steps.
function toRecipe(r) {
    var ings = asList(r.recipeIngredient).map(cleanText).filter(Boolean)
    var steps = []
    flattenSteps(r.recipeInstructions, steps, 0)
    if (!ings.length || !steps.length) return null
    var yieldTxt = Array.isArray(r.recipeYield) ? r.recipeYield.join(" ") : String(r.recipeYield == null ? "" : r.recipeYield)
    var ym = /\d+/.exec(yieldTxt)
    var mins = isoMinutes(r.totalTime) || (isoMinutes(r.prepTime) + isoMinutes(r.cookTime))
    return { name: cleanText(r.name) || "Imported recipe", cat: "My recipes", serves: ym ? +ym[0] || 4 : 4,
             mins: mins, ingredients: ings, steps: steps }
}

// Find the first schema.org Recipe in a web page's JSON-LD scripts. Returns a recipe or null.
function parseRecipeHtml(html) {
    var re = /<script[^>]*type\s*=\s*["']application\/ld\+json["'][^>]*>([\s\S]*?)<\/script>/gi, m
    var src = String(html || "")
    while ((m = re.exec(src))) {
        var data
        try { data = JSON.parse(m[1].trim()) } catch (e) { continue }
        var found = findRecipe(data, 0)
        if (found) { var rec = toRecipe(found); if (rec) return rec }
    }
    return null
}

// Words all have to appear in the name, category or ingredients.
function matches(recipe, query) {
    var words = String(query || "").toLowerCase().split(/\s+/).filter(Boolean)
    if (!words.length) return true
    var hay = (recipe.name + " " + recipe.cat + " " + recipe.ingredients.join(" ")).toLowerCase()
    return words.every(function (w) { return hay.indexOf(w) >= 0 })
}

// Recipes in a category ("All" for every one) that match the search text.
function filterRecipes(all, query, cat) {
    return all.filter(function (r) { return (!cat || cat === "All" || r.cat === cat) && matches(r, query) })
}

if (typeof module !== "undefined") module.exports = {
    CATEGORIES: CATEGORIES, parseNum: parseNum, splitAmount: splitAmount, formatNum: formatNum, scaleLine: scaleLine,
    scaleFactor: scaleFactor, shoppingName: shoppingName, parseTimers: parseTimers, formatDuration: formatDuration,
    clockText: clockText, isoMinutes: isoMinutes, cleanText: cleanText, parseRecipeHtml: parseRecipeHtml,
    matches: matches, filterRecipes: filterRecipes
}
