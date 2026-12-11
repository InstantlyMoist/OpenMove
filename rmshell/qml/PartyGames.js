.pragma library
// Party games for one tablet passed around the table: hidden roles, find the spy, a team word grid,
// and truth-or-dare prompts. Pure logic; every random choice takes an rng() function (default Math.random)
// so the tests can fix the outcome.

function shuffle(a, rng) {
    var r = rng || Math.random, out = a.slice()
    for (var i = out.length - 1; i > 0; i--) {
        var j = Math.floor(r() * (i + 1)), t = out[i]; out[i] = out[j]; out[j] = t
    }
    return out
}

// ---- 1. Hidden roles ------------------------------------------------------------------------
// Crew (the honest folk), Shadows (they must mislead the others) and one Seer (may peek at one
// player's card during the night). Shadows: 1 for 3-4 players, 2 for 5-8, 3 for 9+.
var ROLES = {
    crew: { title: "Crew", text: "You are part of the crew. Work out who the Shadows are. Keep quiet about what you know." },     // t: "Crew"   // t: "You are part of the crew. Work out who the Shadows are. Keep quiet about what you know."
    shadow: { title: "Shadow", text: "You are a Shadow. Blend in. Mislead the crew and avoid being found out." },     // t: "Shadow"   // t: "You are a Shadow. Blend in. Mislead the crew and avoid being found out."
    seer: { title: "Seer", text: "You are the Seer. Once the tablet has gone round, you may look at one other player's card. Keep it secret." }     // t: "Seer"   // t: "You are the Seer. Once the tablet has gone round, you may look at one other player's card. Keep it secret."
}

function roleCounts(n) {
    var shadows = n <= 4 ? 1 : n <= 8 ? 2 : 3
    var seer = n >= 5 ? 1 : 0
    return { shadows: shadows, seer: seer, crew: n - shadows - seer }
}

// Returns one role id per player, in the same order as the names.
function dealRoles(n, rng) {
    var c = roleCounts(n), deck = []
    for (var i = 0; i < c.shadows; i++) deck.push("shadow")
    for (var s = 0; s < c.seer; s++) deck.push("seer")
    while (deck.length < n) deck.push("crew")
    return shuffle(deck, rng)
}

// ---- 2. Find the spy ------------------------------------------------------------------------
var PLACES = [
    "Lighthouse", "Night market", "Public library", "Mountain hut", "Seaside pier", "Railway station",
    "Football stadium", "Desert oasis", "Ice rink", "Harbour ferry", "Village bakery", "Botanic garden",
    "Hot-air balloon", "Submarine", "Space station", "Old castle", "Dentist's waiting room", "Cinema",
    "Airport lounge", "Lemonade stand", "Campsite", "Fishing boat", "Zoo", "Aquarium", "Bowling alley",
    "Mountain railway", "Picnic meadow", "Clock tower", "Textile mill", "Greenhouse", "Chess club",
    "Pottery studio", "Snowy cabin", "Water park", "Tea house", "Museum of rocks", "Lunar base",
    "Tree house", "Bus depot", "Circus tent", "Art gallery", "Hospital ward", "School playground",
    "Shipyard", "Lavender farm", "Cave system", "Waterfall trail", "Market square", "Fire station",
    "Post office", "Subway platform", "Wind farm", "Carnival", "Ski lift", "Beach volleyball court",
    "Old observatory", "Rooftop garden", "Night train", "Tropical rainforest", "Vineyard", "Flea market",
    "Hair salon", "Recording studio", "Robot factory", "Cafe terrace", "Mountain summit", "Traffic jam"
]

// Everyone but the spy sees the place. Returns { place, spy } where spy is an index into names.
function dealSpy(n, places, rng) {
    var pool = places || PLACES
    var r = rng || Math.random
    return { place: pool[Math.floor(r() * pool.length)], spy: Math.floor(r() * n) }
}

// ---- 3. Word grid (two teams, one secret key) ------------------------------------------------
// 25 words in a 5x5 grid. The key gives each word a team: team 1 (Red) gets 9 words and goes first,
// team 2 (Blue) gets 8, 7 are neutral, and one is the Shadow word (whoever touches it loses).
// Clue givers see the key; everyone else only sees the words. Teams take turns to guess.
var WORDS = [
    "anchor", "apple", "arrow", "atlas", "bamboo", "banner", "barrel", "beacon", "bell", "blanket",
    "bottle", "bridge", "bubble", "cactus", "candle", "canyon", "carpet", "castle", "cherry", "circle",
    "clover", "coconut", "compass", "copper", "cradle", "crystal", "dagger", "desert", "diamond", "dragon",
    "drum", "eagle", "engine", "falcon", "feather", "fence", "ferry", "flute", "forest", "fountain",
    "garden", "ginger", "glacier", "globe", "goblet", "harbour", "helmet", "honey", "horizon", "island",
    "jacket", "jigsaw", "jungle", "kettle", "ladder", "lantern", "laser", "lemon", "library", "lizard",
    "magnet", "mango", "marble", "meadow", "mirror", "monkey", "mountain", "needle", "nest", "noodle",
    "ocean", "olive", "orbit", "orchard", "owl", "paddle", "palace", "pencil", "pepper", "piano",
    "pillow", "pirate", "planet", "pocket", "pumpkin", "puzzle", "rabbit", "rainbow", "ribbon", "river",
    "rocket", "saddle", "sailor", "satellite", "scarf", "shadow", "shell", "silver", "spider", "spiral",
    "spring", "square", "statue", "stone", "summit", "sunset", "swan", "tablet", "tiger", "tornado",
    "tunnel", "turtle", "umbrella", "valley", "violin", "volcano", "wagon", "whistle", "window", "wizard"
]

// Shuffles the word list and deals a grid. first is the team that goes first (1 or 2).
function dealGrid(words, rng) {
    var pool = shuffle(words || WORDS, rng).slice(0, 25)
    var first = (rng ? (rng() < 0.5 ? 1 : 2) : (Math.random() < 0.5 ? 1 : 2))
    var second = first === 1 ? 2 : 1
    var team = []
    for (var i = 0; i < 9; i++) team.push(first)
    for (var j = 0; j < 8; j++) team.push(second)
    for (var k = 0; k < 7; k++) team.push(0)
    team.push(3)
    var keys = shuffle(team, rng)
    var cells = []
    for (var c = 0; c < 25; c++) cells.push({ word: pool[c], team: keys[c] })
    return { cells: cells, first: first, turn: first, revealed: [], over: false, winner: 0, msg: "" }
}

function teamName(t) { return t === 1 ? "Red" : t === 2 ? "Blue" : "" }

// Words still hidden that belong to a team.
function wordsLeft(state, team) {
    var n = 0
    for (var i = 0; i < state.cells.length; i++)
        if (state.cells[i].team === team && state.revealed.indexOf(i) < 0) n++
    return n
}

// A team taps a word. Returns a new state (the input is not changed).
function guess(state, i) {
    if (state.over || state.revealed.indexOf(i) >= 0) return state
    var s = { cells: state.cells, first: state.first, turn: state.turn, revealed: state.revealed.concat([i]), over: false, winner: 0, msg: "" }
    var cell = state.cells[i], me = state.turn, other = me === 1 ? 2 : 1
    var word = cell.word
    if (cell.team === 3) {
        s.over = true; s.winner = other
        s.msg = word + " is the Shadow word. " + teamName(me) + " loses; " + teamName(other) + " wins!"
        // t: "%1 is the Shadow word. Red loses; Blue wins!"
        // t: "%1 is the Shadow word. Blue loses; Red wins!"
        return s
    }
    if (cell.team === me) {
        if (wordsLeft(s, me) === 0) {
            s.over = true; s.winner = me
            s.msg = teamName(me) + " found every word and wins!"     // t: "Red found every word and wins!"   // t: "Blue found every word and wins!"
            return s
        }
        s.msg = "Yes, " + word + " is " + teamName(me) + ". Guess again or pass."     // t: "Yes, %1 is Red. Guess again or pass."   // t: "Yes, %1 is Blue. Guess again or pass."
        return s
    }
    // Neutral word, or one of the other team's: the turn passes.
    s.turn = other
    if (wordsLeft(s, other) === 0) {
        s.over = true; s.winner = other
        s.msg = teamName(other) + " found every word and wins!"
        return s
    }
    s.msg = cell.team === 0 ? word + " is neutral. " + teamName(other) + " now."
                            : word + " belongs to " + teamName(other) + ". " + teamName(other) + " now."
    // t: "%1 is neutral. Red now."
    // t: "%1 is neutral. Blue now."
    // t: "%1 belongs to Red. Red now."
    // t: "%1 belongs to Blue. Blue now."
    return s
}

// Pass the turn (a team finishes guessing).
function endTurn(state) {
    if (state.over) return state
    var other = state.turn === 1 ? 2 : 1
    return { cells: state.cells, first: state.first, turn: other, revealed: state.revealed, over: false, winner: 0, msg: teamName(other) + " now." }     // t: "Red now."   // t: "Blue now."
}

// ---- 4. Truth or dare (family friendly, original prompts) -----------------------------------
var TRUTHS = [
    "What is the kindest thing someone has done for you this year?",
    "What is a small thing that makes you unreasonably happy?",
    "Which talent would you most like to have, and why?",
    "What was your favourite thing to do when you were seven?",
    "If you could live in any book for a week, which one would it be?",
    "What is something you are proud of that nobody here knows about?",
    "Which food would you eat every day if you could?",
    "What is the funniest mistake you have made at school or work?",
    "Who was your first best friend, and what did you do together?",
    "What is a place you would love to visit, and what would you do first?",
    "What is a song that always cheers you up?",
    "If you had a day with no rules at all, what would you do?",
    "What is the best gift you have ever given someone?",
    "Which animal do you think you would be, and why?",
    "What is one thing you are looking forward to this month?",
    "What is a skill you taught yourself?",
    "What would you name a planet if you discovered one?",
    "What is the bravest thing you have ever done?",
    "What do you think your house would be called if it had a name?",
    "What is a question you wish people asked you more often?"
]

var DARES = [
    "Speak in a robot voice until your next turn.",
    "Hum the tune of the last song you heard, and let the others guess it.",
    "Do your best impression of a famous cartoon character.",
    "Balance a spoon on your nose for ten seconds.",
    "Tell a joke, and if nobody laughs, tell another.",
    "Make up a four-line poem about the person on your left.",
    "Walk to the other side of the room like a penguin.",
    "Draw a self-portrait with your eyes closed, and show it.",
    "Let the group choose a silly pose for you to hold for ten seconds.",
    "Count backwards from twenty, in a whisper, without a mistake.",
    "Do ten jumping jacks, then name five animals beginning with B.",
    "Give everyone at the table a made-up title, such as Captain of Snacks.",
    "Tell the story of your morning in three words, then in one word.",
    "Pretend to be a news reporter covering the tablet being passed round.",
    "Swap a shoe with the person on your right for the next round.",
    "Say the alphabet backwards, but skip every vowel.",
    "Invent a new board game in one minute and explain it in one sentence.",
    "Do your best dance move for five seconds, no music needed."
]

// Draws a prompt that has not been used yet. deck = { kind: "truth"|"dare", used: [] }.
// When every prompt of a kind has been used, the used list starts again.
function drawPrompt(kind, used, rng) {
    var list = kind === "dare" ? DARES : TRUTHS
    var left = []
    var seen = used || []
    for (var i = 0; i < list.length; i++) if (seen.indexOf(list[i]) < 0) left.push(list[i])
    if (!left.length) { seen = []; left = list.slice() }
    var pick = shuffle(left, rng)[0]
    return { text: pick, used: seen.concat([pick]) }
}

if (typeof module !== "undefined") module.exports = {
    shuffle: shuffle, ROLES: ROLES, roleCounts: roleCounts, dealRoles: dealRoles,
    PLACES: PLACES, dealSpy: dealSpy, WORDS: WORDS, dealGrid: dealGrid, wordsLeft: wordsLeft,
    guess: guess, endTurn: endTurn, teamName: teamName,
    TRUTHS: TRUTHS, DARES: DARES, drawPrompt: drawPrompt
}
