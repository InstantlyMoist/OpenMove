.pragma library
// Helpers for the Journal app.
// prompts are shown via root.t(J.prompt(k)):
// t: "What made you smile today?"
// t: "Describe a small thing you are grateful for right now."
// t: "What is one thing you want to remember about today?"
// t: "Write about someone who helped you recently."
// t: "What are you looking forward to this week?"
// t: "What is weighing on your mind, and what is one small step you could take?"
// t: "Describe your perfect ordinary day."
// t: "What did you learn today?"
// t: "Write a letter to yourself one year from now."
// t: "What is a place you feel calm? Describe it."
// t: "What would you do if you were not afraid?"
// t: "Which habit would you like to build, and why?"
// t: "Describe a meal you enjoyed recently."
// t: "What is something you did well this week?"
// t: "Write about a childhood memory that still feels vivid."
// t: "What song or book has stayed with you lately?"
// t: "What does rest look like for you?"
// t: "Describe the weather and how it made you feel."
// t: "What would you tell your younger self?"
// t: "Who would you like to get in touch with, and what would you say?"
// t: "What are three things that went right today?"
// t: "What are you proud of that nobody knows about?"
// t: "Describe the view from the nearest window."
// t: "What is a decision you are putting off?"
// t: "What makes a good day for you?"
// t: "Write about a mistake and what it taught you."
// t: "What are you curious about at the moment?"
// t: "Describe a person you admire and what you notice about them."
// t: "What do you need more of in your life? Less of?"
// t: "What is one thing you can let go of?"
// t: "Write about the best part of your morning."
// t: "What did you notice today that you usually miss?"
// t: "Describe a goal that matters to you and where you stand."
// t: "What are you avoiding, and why?"
// t: "Write down five things you are looking forward to."
// t: "How are you really feeling right now?"
// t: "What is a small adventure you could have this weekend?"
// t: "What does home mean to you?"
// t: "Which moment today would you replay?"
// t: "What would make tomorrow a good day?"
var PROMPTS = [
    "What made you smile today?", "Describe a small thing you are grateful for right now.", "What is one thing you want to remember about today?",
    "Write about someone who helped you recently.", "What are you looking forward to this week?", "What is weighing on your mind, and what is one small step you could take?",
    "Describe your perfect ordinary day.", "What did you learn today?", "Write a letter to yourself one year from now.",
    "What is a place you feel calm? Describe it.", "What would you do if you were not afraid?", "Which habit would you like to build, and why?",
    "Describe a meal you enjoyed recently.", "What is something you did well this week?", "Write about a childhood memory that still feels vivid.",
    "What song or book has stayed with you lately?", "What does rest look like for you?", "Describe the weather and how it made you feel.",
    "What would you tell your younger self?", "Who would you like to get in touch with, and what would you say?", "What are three things that went right today?",
    "What are you proud of that nobody knows about?", "Describe the view from the nearest window.", "What is a decision you are putting off?",
    "What makes a good day for you?", "Write about a mistake and what it taught you.", "What are you curious about at the moment?",
    "Describe a person you admire and what you notice about them.", "What do you need more of in your life? Less of?", "What is one thing you can let go of?",
    "Write about the best part of your morning.", "What did you notice today that you usually miss?", "Describe a goal that matters to you and where you stand.",
    "What are you avoiding, and why?", "Write down five things you are looking forward to.", "How are you really feeling right now?",
    "What is a small adventure you could have this weekend?", "What does home mean to you?", "Which moment today would you replay?", "What would make tomorrow a good day?"]

function pad(n) { return (n < 10 ? "0" : "") + n }
function key(y, m, d) { return y + "-" + pad(m + 1) + "-" + pad(d) }          // m is 0-based
function parseKey(k) { var p = k.split("-"); return { y: +p[0], m: +p[1] - 1, d: +p[2] } }
function dayNumber(k) { var p = parseKey(k); return Math.floor(Date.UTC(p.y, p.m, p.d) / 86400000) }
function prompt(k) { return PROMPTS[((dayNumber(k) % PROMPTS.length) + PROMPTS.length) % PROMPTS.length] }
function wordCount(s) { var t = (s || "").trim(); return t ? t.split(/\s+/).length : 0 }
function daysIn(y, m) { return new Date(y, m + 1, 0).getDate() }
function startOffset(y, m, ws) { return (new Date(y, m, 1).getDay() - (ws === undefined ? 1 : ws) + 7) % 7 }   // days before the 1st in the first row (ws: 0 Sun, 1 Mon, 6 Sat)
function shift(k, n) { var p = parseKey(k), d = new Date(p.y, p.m, p.d + n); return key(d.getFullYear(), d.getMonth(), d.getDate()) }

function stats(entries, todayKey) {
    var keys = Object.keys(entries).filter(function (k) { return (entries[k] || "").trim().length > 0 })
    var words = 0
    for (var i = 0; i < keys.length; i++) words += wordCount(entries[keys[i]])
    var streak = 0, k = todayKey
    if (keys.indexOf(k) < 0) k = shift(k, -1)
    while (keys.indexOf(k) >= 0) { streak++; k = shift(k, -1) }
    return { count: keys.length, words: words, streak: streak }
}

// nearest day with an entry before (dir<0) or after (dir>0) k, or ""
function adjacent(entries, k, dir) {
    var keys = Object.keys(entries).filter(function (x) { return (entries[x] || "").trim().length > 0 }).sort()
    if (dir < 0) { for (var i = keys.length - 1; i >= 0; i--) if (keys[i] < k) return keys[i] }
    else for (var j = 0; j < keys.length; j++) if (keys[j] > k) return keys[j]
    return ""
}
