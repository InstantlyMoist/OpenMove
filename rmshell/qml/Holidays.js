.pragma library
// Public holidays by region (config.json "holidays": nl, uk, us, de, fr, be, ca, au, ie, es, it, at, ch or none). Pure: no Qt, no root.

function easter(y) {                                   // anonymous Gregorian algorithm
    var a = y % 19, b = Math.floor(y / 100), c = y % 100, d = Math.floor(b / 4), e = b % 4
    var f = Math.floor((b + 8) / 25), g = Math.floor((b - f + 1) / 3), h = (19 * a + b - d - g + 15) % 30
    var i = Math.floor(c / 4), k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = Math.floor((a + 11 * h + 22 * l) / 451)
    var month = Math.floor((h + l - 7 * m + 114) / 31), day = ((h + l - 7 * m + 114) % 31) + 1
    return new Date(y, month - 1, day)
}
function nthWeekday(y, m, wd, n) {        // n-th weekday wd (0 = Sunday) of month m; n = -1 for the last one
    if (n > 0) { var d = new Date(y, m, 1); return new Date(y, m, 1 + (wd - d.getDay() + 7) % 7 + (n - 1) * 7) }
    var e = new Date(y, m + 1, 0); return new Date(y, m, e.getDate() - (e.getDay() - wd + 7) % 7)
}
function holidays(region, y) {
    if (region === "none") return []
    var e = easter(y), add = function(n) { return new Date(e.getFullYear(), e.getMonth(), e.getDate() + n) }
    var common = [[new Date(y, 0, 1), "New Year's Day"], [new Date(y, 11, 25), "Christmas Day"]]
    if (region === "nl") {
        var king = new Date(y, 3, 27); if (king.getDay() === 0) king = new Date(y, 3, 26)
        return common.concat([[add(-2), "Good Friday"], [e, "Easter Sunday"], [add(1), "Easter Monday"], [king, "King's Day"],
            [new Date(y, 4, 5), "Liberation Day"], [add(39), "Ascension Day"], [add(49), "Whit Sunday"], [add(50), "Whit Monday"],
            [new Date(y, 11, 5), "Sinterklaas"], [new Date(y, 11, 26), "Boxing Day"], [new Date(y, 11, 31), "New Year's Eve"]])
    }
    if (region === "uk") return common.concat([[add(-2), "Good Friday"], [add(1), "Easter Monday"], [nthWeekday(y, 4, 1, 1), "Early May bank holiday"],
            [nthWeekday(y, 4, 1, -1), "Spring bank holiday"], [nthWeekday(y, 7, 1, -1), "Summer bank holiday"], [new Date(y, 11, 26), "Boxing Day"]])
    if (region === "us") return common.concat([[nthWeekday(y, 0, 1, 3), "Martin Luther King Jr. Day"], [nthWeekday(y, 1, 1, 3), "Presidents' Day"],
            [nthWeekday(y, 4, 1, -1), "Memorial Day"], [new Date(y, 5, 19), "Juneteenth"], [new Date(y, 6, 4), "Independence Day"],
            [nthWeekday(y, 8, 1, 1), "Labor Day"], [nthWeekday(y, 9, 1, 2), "Columbus Day"], [new Date(y, 10, 11), "Veterans Day"],
            [nthWeekday(y, 10, 4, 4), "Thanksgiving"]])
    if (region === "de") return common.concat([[add(-2), "Karfreitag"], [add(1), "Ostermontag"], [new Date(y, 4, 1), "Tag der Arbeit"],
            [add(39), "Christi Himmelfahrt"], [add(50), "Pfingstmontag"], [new Date(y, 9, 3), "Tag der Deutschen Einheit"], [new Date(y, 11, 26), "2. Weihnachtstag"]])
    var D = function(m, d) { return new Date(y, m, d) }, N = nthWeekday
    var mondayBefore = function(m, d) { var x = new Date(y, m, d); return new Date(y, m, d - (x.getDay() + 6) % 7 - (x.getDay() === 1 ? 7 : 0)) }
    if (region === "fr") return common.concat([[add(1), "Lundi de Paques"], [D(4, 1), "Fete du Travail"], [D(4, 8), "Victoire 1945"],
            [add(39), "Ascension"], [add(50), "Lundi de Pentecote"], [D(6, 14), "Fete nationale"], [D(7, 15), "Assomption"],
            [D(10, 1), "Toussaint"], [D(10, 11), "Armistice 1918"]])
    if (region === "be") return common.concat([[add(1), "Paasmaandag"], [D(4, 1), "Dag van de Arbeid"], [add(39), "O.L.H. Hemelvaart"],
            [add(50), "Pinkstermaandag"], [D(6, 21), "Nationale feestdag"], [D(7, 15), "O.L.V. Hemelvaart"], [D(10, 1), "Allerheiligen"], [D(10, 11), "Wapenstilstand"]])
    if (region === "ca") return common.concat([[add(-2), "Good Friday"], [mondayBefore(4, 25), "Victoria Day"], [D(6, 1), "Canada Day"],
            [N(y, 8, 1, 1), "Labour Day"], [D(8, 30), "Truth and Reconciliation"], [N(y, 9, 1, 2), "Thanksgiving"], [D(10, 11), "Remembrance Day"], [D(11, 26), "Boxing Day"]])
    if (region === "au") {
        var ny = D(0, 1), au = [[ny, "New Year's Day"], [D(0, 26), "Australia Day"], [add(-2), "Good Friday"], [add(-1), "Easter Saturday"], [e, "Easter Sunday"], [add(1), "Easter Monday"],
            [D(3, 25), "ANZAC Day"], [D(11, 25), "Christmas Day"], [D(11, 26), "Boxing Day"]]
        return au
    }
    if (region === "ie") {
        var brig = D(1, 1); brig = brig.getDay() === 5 ? brig : N(y, 1, 1, 1)
        return common.concat([[brig, "St Brigid's Day"], [D(2, 17), "St Patrick's Day"], [add(1), "Easter Monday"], [N(y, 4, 1, 1), "May bank holiday"],
            [N(y, 5, 1, 1), "June bank holiday"], [N(y, 7, 1, 1), "August bank holiday"], [N(y, 9, 1, -1), "October bank holiday"], [D(11, 26), "St Stephen's Day"]])
    }
    if (region === "es") return common.concat([[D(0, 6), "Epifania"], [add(-2), "Viernes Santo"], [D(4, 1), "Dia del Trabajo"], [D(7, 15), "Asuncion"],
            [D(9, 12), "Fiesta Nacional"], [D(10, 1), "Todos los Santos"], [D(11, 6), "Dia de la Constitucion"], [D(11, 8), "Inmaculada Concepcion"]])
    if (region === "it") return common.concat([[D(0, 6), "Epifania"], [e, "Pasqua"], [add(1), "Lunedi dell'Angelo"], [D(3, 25), "Festa della Liberazione"],
            [D(4, 1), "Festa del Lavoro"], [D(5, 2), "Festa della Repubblica"], [D(7, 15), "Ferragosto"], [D(10, 1), "Ognissanti"],
            [D(11, 8), "Immacolata"], [D(11, 26), "Santo Stefano"]])
    if (region === "at") return common.concat([[D(0, 6), "Heilige Drei Koenige"], [add(1), "Ostermontag"], [D(4, 1), "Staatsfeiertag"], [add(39), "Christi Himmelfahrt"],
            [add(50), "Pfingstmontag"], [add(60), "Fronleichnam"], [D(7, 15), "Mariae Himmelfahrt"], [D(9, 26), "Nationalfeiertag"],
            [D(10, 1), "Allerheiligen"], [D(11, 8), "Mariae Empfaengnis"], [D(11, 26), "Stefanitag"]])
    if (region === "ch") return common.concat([[D(0, 2), "Berchtoldstag"], [add(-2), "Karfreitag"], [add(1), "Ostermontag"], [add(39), "Auffahrt"],
            [add(50), "Pfingstmontag"], [D(7, 1), "Bundesfeier"], [D(11, 26), "Stephanstag"]])
    return common
}
function nextHoliday(region, d) {           // [date, name, "today" | "in N days"] within 60 days, or null
    // t: "today"  // t: "tomorrow"  // t: "in %1 days"
    var t0 = new Date(d.getFullYear(), d.getMonth(), d.getDate()), best = null
    var hs = holidays(region, d.getFullYear()).concat(holidays(region, d.getFullYear() + 1))
    for (var i = 0; i < hs.length; i++) { var n = Math.round((hs[i][0] - t0) / 86400000); if (n >= 0 && n <= 60 && (!best || n < best[3])) best = [hs[i][0], hs[i][1], n === 0 ? "today" : n === 1 ? "tomorrow" : "in " + n + " days", n] }
    return best
}

if (typeof module !== "undefined") module.exports = { easter: easter, nthWeekday: nthWeekday, holidays: holidays, nextHoliday: nextHoliday }
