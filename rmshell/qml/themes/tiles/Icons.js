.pragma library
var pages = { notes: "notes", news: "news", weather: "weather", calendar: "calendar", timer: "timer", sudoku: "sudoku",
              calc: "calc", system: "system", apps: "apps", sleep: "sleep" }
function icon(page) {
    if (pages[page]) return "icons/" + pages[page] + ".svg"
    var p = String(page).toLowerCase()
    if (p.indexOf("clock") >= 0 || p.indexOf("stopwatch") >= 0 || p.indexOf("pomodoro") >= 0) return "icons/clock.svg"
    if (p.indexOf("book") >= 0 || p.indexOf("wiki") >= 0 || p.indexOf("journal") >= 0) return "icons/book.svg"
    if (p.indexOf("chess") >= 0 || p.indexOf("game") >= 0 || p.indexOf("doom") >= 0) return "icons/game.svg"
    return "icons/star.svg"
}
var colors = ["#1f4fd8", "#00897b", "#c2185b", "#e65100", "#5a9a00", "#c62828", "#6a1b9a"]
