const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { load } = require("./run.js")
const R = load("RecipesLib")
const { RECIPES } = load("RecipesData")

test("amounts: whole numbers, fractions, mixed numbers, unicode, decimal comma", () => {
    assert.equal(R.parseNum("2"), 2)
    assert.equal(R.parseNum("1/2"), 0.5)
    assert.equal(R.parseNum("1 1/2"), 1.5)
    assert.equal(R.parseNum("1½"), 1.5)
    assert.equal(R.parseNum("½"), 0.5)
    assert.equal(R.parseNum("0,5"), 0.5)
    assert.ok(Number.isNaN(R.parseNum("pinch")))
})

test("splitAmount: leading amount, range and remainder", () => {
    assert.deepEqual(R.splitAmount("2 eggs"), { a: 2, b: null, rest: " eggs" })
    assert.deepEqual(R.splitAmount("250g flour"), { a: 250, b: null, rest: "g flour" })
    assert.deepEqual(R.splitAmount("2-3 apples"), { a: 2, b: 3, rest: " apples" })
    assert.deepEqual(R.splitAmount("1 1/2 cups milk"), { a: 1.5, b: null, rest: " cups milk" })
    assert.equal(R.splitAmount("Salt and pepper"), null)
    assert.equal(R.splitAmount("a pinch of salt"), null)
})

test("formatNum: kitchen fractions and mixed numbers", () => {
    assert.equal(R.formatNum(0.5), "1/2")
    assert.equal(R.formatNum(1.5), "1 1/2")
    assert.equal(R.formatNum(2), "2")
    assert.equal(R.formatNum(2.25), "2 1/4")
    assert.equal(R.formatNum(1 / 3), "1/3")
    assert.equal(R.formatNum(2.999), "3")
    assert.equal(R.formatNum(1.2), "1.2")
    assert.equal(R.formatNum(0), "0")
    assert.equal(R.formatNum(120), "120")
})

test("scaleLine: changes only the amount and keeps the rest", () => {
    assert.equal(R.scaleLine("2 eggs", 1.5), "3 eggs")
    assert.equal(R.scaleLine("1 egg", 0.5), "1/2 egg")
    assert.equal(R.scaleLine("250 g flour", 2), "500 g flour")
    assert.equal(R.scaleLine("1 1/2 cups milk", 2), "3 cups milk")
    assert.equal(R.scaleLine("2-3 apples", 2), "4 - 6 apples")
    assert.equal(R.scaleLine("Salt and pepper", 3), "Salt and pepper")
    assert.equal(R.scaleLine("2 eggs", 1), "2 eggs")
    assert.equal(R.scaleLine("250g flour", 0.5), "125g flour")
    assert.equal(R.scaleFactor(4, 6), 1.5)
    assert.equal(R.scaleFactor(0, 6), 1)
})

test("shoppingName: plain item names for the shopping list", () => {
    assert.equal(R.shoppingName("400 g tinned chickpeas, drained"), "Tinned chickpeas")
    assert.equal(R.shoppingName("2 cloves garlic, crushed"), "Garlic")
    assert.equal(R.shoppingName("1 rookworst (smoked sausage, about 300 g)"), "Rookworst")
    assert.equal(R.shoppingName("3 tbsp olive oil"), "Olive oil")
    assert.equal(R.shoppingName("2 eggs"), "Eggs")
    assert.equal(R.shoppingName("Salt and pepper"), "Salt and pepper")
})

test("parseTimers: durations in step text", () => {
    assert.deepEqual(R.parseTimers("Bake for 25 minutes until golden."), [1500])
    assert.deepEqual(R.parseTimers("Simmer for 1 hour 30 minutes."), [5400])
    assert.deepEqual(R.parseTimers("Cook 5 to 10 minutes, then rest 30 seconds."), [600, 30])
    assert.deepEqual(R.parseTimers("Rest for half an hour."), [1800])
    assert.deepEqual(R.parseTimers("Leave for an hour."), [3600])
    assert.deepEqual(R.parseTimers("Stir until smooth."), [])
    assert.deepEqual(R.parseTimers("Mince the garlic."), [])
})

test("formatDuration and clockText", () => {
    assert.equal(R.formatDuration(1500), "25 min")
    assert.equal(R.formatDuration(5400), "1 h 30 min")
    assert.equal(R.formatDuration(45), "45 s")
    assert.equal(R.clockText(299), "4:59")
    assert.equal(R.clockText(3725), "1:02:05")
    assert.equal(R.clockText(-4), "0:00")
})

test("isoMinutes: ISO 8601 durations", () => {
    assert.equal(R.isoMinutes("PT1H30M"), 90)
    assert.equal(R.isoMinutes("PT45M"), 45)
    assert.equal(R.isoMinutes("P1DT2H"), 1560)
    assert.equal(R.isoMinutes("soon"), 0)
    assert.equal(R.isoMinutes(undefined), 0)
})

test("parseRecipeHtml: reads the schema.org Recipe from a saved page", () => {
    const html = fs.readFileSync(path.join(__dirname, "fixtures", "recipe-page.html"), "utf8")
    const r = R.parseRecipeHtml(html)
    assert.ok(r)
    assert.equal(r.name, "Easy Pancakes & More")
    assert.equal(r.serves, 4)
    assert.equal(r.mins, 65)
    assert.equal(r.cat, "My recipes")
    assert.deepEqual(r.ingredients, ["1 1/2 cups plain flour", "2 eggs", "300 ml milk", "1 pinch of salt", "1'2 tsp baking powder"])
    assert.deepEqual(r.steps, [
        "Whisk the flour and eggs together.",
        "Add the milk slowly. Rest for 10 minutes.",
        "Fry each pancake for 2 minutes.",
    ])
})

test("parseRecipeHtml: plain string instructions, top-level Recipe, and misses", () => {
    const page = '<script type="application/ld+json">{"@type":"Recipe","name":"Toast","recipeYield":6,' +
        '"recipeIngredient":["2 slices bread"],"recipeInstructions":"Toast it.\\nEat it."}</script>'
    const r = R.parseRecipeHtml(page)
    assert.equal(r.serves, 6)
    assert.equal(r.mins, 0)
    assert.deepEqual(r.steps, ["Toast it.", "Eat it."])
    assert.equal(R.parseRecipeHtml("<p>no recipe here</p>"), null)
    assert.equal(R.parseRecipeHtml('<script type="application/ld+json">{broken</script>'), null)
    assert.equal(R.parseRecipeHtml('<script type="application/ld+json">{"@type":"Article"}</script>'), null)
    assert.equal(R.parseRecipeHtml('<script type="application/ld+json">{"@type":"Recipe","name":"X","recipeIngredient":["1 egg"]}</script>'), null)
})

test("search and category filter", () => {
    const all = RECIPES.concat([{ id: "x", name: "Mine", cat: "My recipes", serves: 1, mins: 1, ingredients: ["Chickpeas"], steps: ["Go"] }])
    assert.ok(R.filterRecipes(all, "", "All").length === all.length)
    assert.ok(R.filterRecipes(all, "chickpea", "All").some(r => r.id === "x"))
    assert.ok(R.filterRecipes(all, "chickpea", "Mains").every(r => r.cat === "Mains"))
    assert.ok(R.filterRecipes(all, "stamppot boerenkool", "All").every(r => /boerenkool/i.test(r.name + r.ingredients.join(" "))))
    assert.equal(R.filterRecipes(all, "zzzz-no-match", "All").length, 0)
})

test("built-in recipes are well formed", () => {
    const ids = new Set()
    assert.ok(RECIPES.length >= 55)
    for (const r of RECIPES) {
        assert.ok(!ids.has(r.id), "duplicate id " + r.id)
        ids.add(r.id)
        assert.ok(R.CATEGORIES.includes(r.cat), r.id + " category")
        assert.ok(r.serves > 0 && r.mins > 0, r.id + " serves and time")
        assert.ok(r.ingredients.length >= 2, r.id + " ingredients")
        assert.ok(r.steps.length >= 2, r.id + " steps")
        for (const s of r.steps) assert.ok(s.length < 320, r.id + " long step")
    }
    const dutch = RECIPES.filter(r => r.cat === "Dutch classics").map(r => r.name).join(" ")
    for (const w of ["Stamppot", "Erwtensoep", "Pannenkoeken", "Poffertjes", "Appeltaart"]) assert.ok(dutch.includes(w), w)
})
