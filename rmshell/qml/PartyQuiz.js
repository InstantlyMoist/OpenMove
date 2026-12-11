.pragma library
// Quiz night for several tablets. The host reads each question; players answer with a choice, or in
// "buzz" mode the first tablet to buzz in gets to answer. Scoring is in reveal(). Pure: no Qt, no root.

// Our own questions: { q, opts, a (index of the right option) }.
var BANK = [
    { q: "Which planet is known as the Red Planet?", opts: ["Venus", "Mars", "Jupiter", "Mercury"], a: 1 },
    { q: "How many sides does a hexagon have?", opts: ["4", "5", "6", "8"], a: 2 },
    { q: "Which is the largest ocean on Earth?", opts: ["Atlantic", "Indian", "Pacific", "Arctic"], a: 2 },
    { q: "What is the capital of Australia?", opts: ["Sydney", "Melbourne", "Canberra", "Perth"], a: 2 },
    { q: "Who wrote “Pride and Prejudice”?", opts: ["Charlotte Brontë", "Jane Austen", "George Eliot", "Mary Shelley"], a: 1 },
    { q: "Which gas do plants take in for photosynthesis?", opts: ["Oxygen", "Nitrogen", "Carbon dioxide", "Helium"], a: 2 },
    { q: "How many strings does a standard violin have?", opts: ["4", "3", "5", "6"], a: 0 },
    { q: "In which year did the Second World War end?", opts: ["1918", "1939", "1945", "1950"], a: 2 },
    { q: "What is the chemical symbol for gold?", opts: ["Ag", "Go", "Au", "Gd"], a: 2 },
    { q: "Which is the smallest prime number?", opts: ["1", "2", "3", "5"], a: 1 },
    { q: "Kyoto is a city in which country?", opts: ["China", "Japan", "Korea", "Thailand"], a: 1 },
    { q: "How many legs does a spider have?", opts: ["6", "8", "10", "12"], a: 1 },
    { q: "Which river is the longest in Africa?", opts: ["Congo", "Niger", "Nile", "Zambezi"], a: 2 },
    { q: "How many keys does a standard piano have?", opts: ["66", "76", "88", "96"], a: 2 },
    { q: "Which bird cannot fly and lives in Antarctica?", opts: ["Ostrich", "Penguin", "Kiwi", "Puffin"], a: 1 },
    { q: "What is frozen water called?", opts: ["Ice", "Sleet", "Frost", "Hail"], a: 0 },
    { q: "Which painter cut off part of his own ear?", opts: ["Claude Monet", "Pablo Picasso", "Vincent van Gogh", "Salvador Dalí"], a: 2 },
    { q: "How many minutes are in three hours?", opts: ["150", "160", "180", "200"], a: 2 },
    { q: "Which metal is liquid at room temperature?", opts: ["Iron", "Mercury", "Lead", "Tin"], a: 1 },
    { q: "Which city is home to the Rijksmuseum?", opts: ["Rotterdam", "Utrecht", "Amsterdam", "The Hague"], a: 2 },
    { q: "What is the hardest natural substance?", opts: ["Diamond", "Quartz", "Topaz", "Granite"], a: 0 },
    { q: "How many continents are usually counted?", opts: ["5", "6", "7", "8"], a: 2 },
    { q: "Who painted the Mona Lisa?", opts: ["Michelangelo", "Raphael", "Leonardo da Vinci", "Donatello"], a: 2 },
    { q: "At sea level, what is the boiling point of water in Celsius?", opts: ["90", "100", "110", "212"], a: 1 },
    { q: "Which sea lies between Italy and Greece?", opts: ["Ionian Sea", "Dead Sea", "Red Sea", "Baltic Sea"], a: 0 },
    { q: "Which tree produces acorns?", opts: ["Pine", "Birch", "Oak", "Maple"], a: 2 },
    { q: "What do bees make?", opts: ["Silk", "Honey", "Milk", "Amber"], a: 1 },
    { q: "Which Japanese dish is raw fish served over rice?", opts: ["Tacos", "Sushi", "Paella", "Pasta"], a: 1 }
]

// Pick n questions in a random order (the host's set for one evening).
function pick(n, rand) {
    var r = rand || Math.random, idx = BANK.map(function (_, i) { return i })
    for (var i = idx.length - 1; i > 0; i--) { var j = Math.floor(r() * (i + 1)); var t = idx[i]; idx[i] = idx[j]; idx[j] = t }
    return idx.slice(0, Math.min(n, idx.length))
}

// mode: "answer" (everyone answers) or "buzz" (first buzz wins the question).
function create(ids, mode, count, rand) {
    var scores = {}
    ids.forEach(function (id) { scores[id] = 0 })
    return { ids: ids.slice(), mode: mode === "buzz" ? "buzz" : "answer", qs: pick(count, rand), n: 0,
        phase: "asking", answers: {}, order: [], buzzed: null, scores: scores, over: false, last: null }
}

function current(state) { return BANK[state.qs[state.n]] }

// Buzz in (buzz mode only): the first tablet to press gets the question. Returns { ok, error }.
function buzz(state, id) {
    // t: "The question is closed."
    if (state.phase !== "asking") return { ok: false, error: "The question is closed." }
    // t: "This round is for answering, not buzzing."
    if (state.mode !== "buzz") return { ok: false, error: "This round is for answering, not buzzing." }
    // t: "Someone else got there first."
    if (state.buzzed) return { ok: false, error: "Someone else got there first." }
    // t: "You are not in this game."
    if (state.ids.indexOf(id) < 0) return { ok: false, error: "You are not in this game." }
    state.buzzed = id
    return { ok: true }
}

// Record an answer. In buzz mode only the buzzing tablet may answer. Returns { ok, error }.
function answer(state, id, choice) {
    if (state.phase !== "asking") return { ok: false, error: "The question is closed." }
    if (state.ids.indexOf(id) < 0) return { ok: false, error: "You are not in this game." }
    // t: "Only the buzzing tablet can answer."
    if (state.mode === "buzz" && state.buzzed !== id) return { ok: false, error: "Only the buzzing tablet can answer." }
    // t: "You already answered."
    if (state.answers[id] !== undefined) return { ok: false, error: "You already answered." }
    // t: "Pick one of the options."
    if (!(choice >= 0 && choice <= 3)) return { ok: false, error: "Pick one of the options." }
    state.answers[id] = choice
    state.order.push(id)
    return { ok: true }
}

// Score the question and show the answer. Answer mode: 10 for right, +5 bonus to the first right answer.
// Buzz mode: 10 for a right answer by the buzzing tablet, -5 for a wrong one, nothing if nobody buzzed.
function reveal(state) {
    if (state.phase !== "asking") return null
    var q = current(state), gain = {}
    state.phase = "revealed"
    var first = true
    if (state.mode === "buzz") {
        if (state.buzzed) {
            var mine = state.answers[state.buzzed]
            if (mine === q.a) gain[state.buzzed] = 10
            else if (mine !== undefined) gain[state.buzzed] = -5
        }
    } else {
        state.order.forEach(function (id) {
            if (state.answers[id] === q.a) { gain[id] = 10 + (first ? 5 : 0); first = false }
        })
    }
    Object.keys(gain).forEach(function (id) { state.scores[id] += gain[id] })
    state.last = { answer: q.a, gain: gain, answers: Object.assign({}, state.answers) }
    return state.last
}

// Go to the next question, or finish after the last one.
function next(state) {
    if (state.phase !== "revealed") return
    state.n += 1
    state.phase = "asking"
    state.answers = {}
    state.order = []
    state.buzzed = null
    state.last = null
    if (state.n >= state.qs.length) state.over = true
}

// Highest score first: [{id, score}]. Ties share the same place.
function standings(state) {
    return state.ids.map(function (id) { return { id: id, score: state.scores[id] } }).sort(function (a, b) { return b.score - a.score })
}

function publicView(state) {
    return { n: state.n, total: state.qs.length, phase: state.phase, mode: state.mode, buzzed: state.buzzed,
        answered: Object.keys(state.answers), scores: Object.assign({}, state.scores), over: state.over,
        question: state.over ? null : { q: current(state).q, opts: current(state).opts.slice() }, last: state.last }
}

if (typeof module !== "undefined") module.exports = { BANK: BANK, pick: pick, create: create, current: current, buzz: buzz,
    answer: answer, reveal: reveal, next: next, standings: standings, publicView: publicView }
