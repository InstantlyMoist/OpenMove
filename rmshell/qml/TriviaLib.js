.pragma library
// Trivia helpers: offline question bank [category, question, correct, wrong, wrong, wrong] and entity decoding.
// t: "Mixed"
// t: "Science"
// t: "Geography"
// t: "History"
// t: "Culture"
var cats = ["Mixed", "Science", "Geography", "History", "Culture"]
var apiCat = { Science: 17, Geography: 22, History: 23, Culture: 25 }
var bank = [
["Science", "Which planet in our solar system has the most moons (as of recent counts)?", "Saturn", "Jupiter", "Neptune", "Mars"],
["Science", "What gas do plants absorb from the air for photosynthesis?", "Carbon dioxide", "Oxygen", "Nitrogen", "Helium"],
["Science", "What is the chemical symbol for gold?", "Au", "Ag", "Gd", "Go"],
["Science", "How many bones does an adult human body normally have?", "206", "212", "186", "250"],
["Science", "What is the hardest natural substance on Earth?", "Diamond", "Quartz", "Granite", "Steel"],
["Science", "Which blood cells carry oxygen around the body?", "Red blood cells", "White blood cells", "Platelets", "Plasma"],
["Science", "What is the closest star to Earth?", "The Sun", "Proxima Centauri", "Sirius", "Polaris"],
["Science", "What force keeps the planets in orbit around the Sun?", "Gravity", "Magnetism", "Friction", "Inertia"],
["Science", "At sea level, at what temperature in degrees Celsius does water boil?", "100", "90", "120", "212"],
["Science", "Which organ pumps blood around the human body?", "The heart", "The liver", "The lungs", "The kidneys"],
["Science", "What is the most abundant gas in Earth's atmosphere?", "Nitrogen", "Oxygen", "Carbon dioxide", "Argon"],
["Science", "What is the chemical formula for table salt?", "NaCl", "KCl", "H2O", "CaCO3"],
["Science", "Which scientist developed the theory of general relativity?", "Albert Einstein", "Isaac Newton", "Niels Bohr", "Galileo Galilei"],
["Science", "What is the SI unit of electrical resistance?", "Ohm", "Volt", "Watt", "Ampere"],
["Science", "Which part of a plant absorbs water from the soil?", "Roots", "Leaves", "Petals", "Stem"],
["Science", "Approximately how long does light from the Sun take to reach Earth?", "About 8 minutes", "About 8 seconds", "About 8 hours", "About 1 day"],
["Science", "What type of animal is a dolphin?", "A mammal", "A fish", "A reptile", "An amphibian"],
["Science", "Which element has the atomic number 1?", "Hydrogen", "Helium", "Lithium", "Carbon"],
["Science", "What is the powerhouse of the cell?", "Mitochondria", "Nucleus", "Ribosome", "Golgi apparatus"],
["Science", "Which planet is known as the Red Planet?", "Mars", "Venus", "Mercury", "Jupiter"],
["Science", "What is the study of fungi called?", "Mycology", "Botany", "Zoology", "Entomology"],
["Geography", "What is the capital city of Australia?", "Canberra", "Sydney", "Melbourne", "Perth"],
["Geography", "Which is the longest river in Africa?", "The Nile", "The Congo", "The Niger", "The Zambezi"],
["Geography", "Which country has the largest land area in the world?", "Russia", "Canada", "China", "United States"],
["Geography", "What is the capital of Canada?", "Ottawa", "Toronto", "Vancouver", "Montreal"],
["Geography", "Mount Kilimanjaro is found in which country?", "Tanzania", "Kenya", "Uganda", "Ethiopia"],
["Geography", "Which ocean is the largest?", "Pacific Ocean", "Atlantic Ocean", "Indian Ocean", "Arctic Ocean"],
["Geography", "Which European city is known as the City of Canals and sits on a lagoon?", "Venice", "Bruges", "Amsterdam", "Stockholm"],
["Geography", "What is the capital of Japan?", "Tokyo", "Kyoto", "Osaka", "Nagoya"],
["Geography", "Which desert is the largest hot desert in the world?", "Sahara", "Gobi", "Kalahari", "Arabian"],
["Geography", "Which country is home to the city of Marrakesh?", "Morocco", "Egypt", "Tunisia", "Algeria"],
["Geography", "What is the smallest country in the world by area?", "Vatican City", "Monaco", "San Marino", "Liechtenstein"],
["Geography", "Which river flows through Paris?", "The Seine", "The Loire", "The Rhine", "The Thames"],
["Geography", "On which continent is Argentina?", "South America", "North America", "Africa", "Europe"],
["Geography", "What is the capital of Brazil?", "Brasilia", "Rio de Janeiro", "Sao Paulo", "Salvador"],
["Geography", "Which mountain range separates Europe from Asia in Russia?", "The Urals", "The Alps", "The Andes", "The Carpathians"],
["Geography", "Which country has the most inhabitants (as of the mid-2020s)?", "India", "United States", "Indonesia", "Brazil"],
["Geography", "Lake Titicaca lies on the border of Peru and which other country?", "Bolivia", "Chile", "Ecuador", "Colombia"],
["Geography", "What is the capital of Norway?", "Oslo", "Bergen", "Stockholm", "Helsinki"],
["Geography", "The island of Sicily belongs to which country?", "Italy", "Greece", "Spain", "France"],
["Geography", "Which strait separates Spain from Morocco?", "Strait of Gibraltar", "Bosphorus", "Strait of Hormuz", "Dover Strait"],
["Geography", "Which of these countries is landlocked?", "Switzerland", "Portugal", "Belgium", "Denmark"],
["History", "In which year did the Second World War end?", "1945", "1939", "1941", "1950"],
["History", "Who was the first President of the United States?", "George Washington", "Thomas Jefferson", "Abraham Lincoln", "John Adams"],
["History", "Which ancient civilisation built the pyramids at Giza?", "The Egyptians", "The Romans", "The Greeks", "The Persians"],
["History", "In which year did the Berlin Wall fall?", "1989", "1979", "1991", "1985"],
["History", "Who was the first person to walk on the Moon?", "Neil Armstrong", "Buzz Aldrin", "Yuri Gagarin", "John Glenn"],
["History", "Which empire was ruled by Julius Caesar?", "The Roman Empire", "The Ottoman Empire", "The Byzantine Empire", "The Persian Empire"],
["History", "The Magna Carta was signed in which country?", "England", "France", "Spain", "Scotland"],
["History", "Which ship sank on its maiden voyage in 1912?", "The Titanic", "The Lusitania", "The Britannic", "The Mayflower"],
["History", "Who was known as the Maid of Orleans?", "Joan of Arc", "Marie Antoinette", "Catherine de Medici", "Eleanor of Aquitaine"],
["History", "The French Revolution began in which year?", "1789", "1776", "1804", "1815"],
["History", "Which explorer is credited with reaching the Americas in 1492?", "Christopher Columbus", "Vasco da Gama", "Ferdinand Magellan", "James Cook"],
["History", "Who led the Soviet Union during most of the Second World War?", "Joseph Stalin", "Vladimir Lenin", "Leon Trotsky", "Nikita Khrushchev"],
["History", "Which wall was built by the Roman emperor Hadrian across northern Britain?", "Hadrian's Wall", "Offa's Dyke", "The Antonine Wall", "The Great Wall"],
["History", "In which century did the Industrial Revolution begin in Britain?", "18th century", "16th century", "20th century", "14th century"],
["History", "Which civilisation built Machu Picchu?", "The Inca", "The Aztec", "The Maya", "The Olmec"],
["History", "Who was the British Prime Minister for most of the Second World War?", "Winston Churchill", "Neville Chamberlain", "Clement Attlee", "Anthony Eden"],
["History", "Which year did the first powered aeroplane flight by the Wright brothers take place?", "1903", "1895", "1912", "1920"],
["History", "The Renaissance began in which country?", "Italy", "France", "England", "Germany"],
["History", "What was the name of the ship that carried the Pilgrims to America in 1620?", "The Mayflower", "The Santa Maria", "The Endeavour", "The Beagle"],
["History", "Which Chinese dynasty began the construction of the Great Wall's first unified version?", "Qin", "Ming", "Han", "Tang"],
["Culture", "Who painted the Mona Lisa?", "Leonardo da Vinci", "Michelangelo", "Raphael", "Rembrandt"],
["Culture", "Who wrote the play Romeo and Juliet?", "William Shakespeare", "Charles Dickens", "Oscar Wilde", "Christopher Marlowe"],
["Culture", "How many strings does a standard violin have?", "4", "5", "6", "7"],
["Culture", "Which composer wrote the Ninth Symphony that includes the Ode to Joy?", "Beethoven", "Mozart", "Bach", "Brahms"],
["Culture", "In which sport would you perform a slam dunk?", "Basketball", "Volleyball", "Handball", "Tennis"],
["Culture", "Which author created the detective Sherlock Holmes?", "Arthur Conan Doyle", "Agatha Christie", "Edgar Allan Poe", "Raymond Chandler"],
["Culture", "How many players are on the pitch for one football (soccer) team during a match?", "11", "9", "10", "12"],
["Culture", "Which Dutch painter is famous for The Starry Night?", "Vincent van Gogh", "Johannes Vermeer", "Rembrandt", "Piet Mondrian"],
["Culture", "What is the main ingredient of guacamole?", "Avocado", "Tomato", "Pea", "Cucumber"],
["Culture", "In which city were the first modern Olympic Games held in 1896?", "Athens", "Paris", "London", "Rome"],
["Culture", "Which instrument has black and white keys and hammers that strike strings?", "Piano", "Accordion", "Harpsichord", "Organ"],
["Culture", "Who wrote the novel 1984?", "George Orwell", "Aldous Huxley", "Ray Bradbury", "H. G. Wells"],
["Culture", "How many rings are on the Olympic flag?", "5", "4", "6", "7"],
["Culture", "Which country is the origin of the martial art judo?", "Japan", "China", "Korea", "Thailand"],
["Culture", "What is the name of the toy blocks brand from Denmark?", "LEGO", "Duplo Bricks", "Playmo", "K'Nex"],
["Culture", "Which famous ballet features a Sugar Plum Fairy?", "The Nutcracker", "Swan Lake", "Giselle", "Sleeping Beauty"],
["Culture", "Who wrote the Harry Potter novels?", "J. K. Rowling", "Roald Dahl", "C. S. Lewis", "Philip Pullman"],
["Culture", "Which sport uses the terms love, deuce and advantage?", "Tennis", "Badminton", "Squash", "Table tennis"],
["Culture", "What does a chef mean by the term mise en place?", "Everything prepared and in its place", "A type of French sauce", "A sharp knife cut", "Slow cooking"],
["Culture", "Which Italian city is home to the leaning tower?", "Pisa", "Florence", "Verona", "Siena"],
["Science", "What is the largest organ of the human body?", "The skin", "The liver", "The brain", "The small intestine"],
["Geography", "Which U.S. state is made up entirely of islands?", "Hawaii", "Alaska", "Maine", "Florida"],
["History", "Which Egyptian queen was the last active ruler of the Ptolemaic Kingdom?", "Cleopatra", "Nefertiti", "Hatshepsut", "Isis"],
["Culture", "What colour are the stars on the flag of the European Union?", "Yellow", "White", "Red", "Blue"]
]
var ent = { quot: '"', amp: "&", lt: "<", gt: ">", apos: "'", nbsp: " ", eacute: "é", egrave: "è", ecirc: "ê", aacute: "á", agrave: "à", acirc: "â", auml: "ä", ouml: "ö", uuml: "ü", Auml: "Ä", Ouml: "Ö", Uuml: "Ü", szlig: "ß", ntilde: "ñ", ccedil: "ç", iacute: "í", oacute: "ó", ocirc: "ô", uacute: "ú", Eacute: "É", aring: "å", Aring: "Å", oslash: "ø", ldquo: "“", rdquo: "”", lsquo: "‘", rsquo: "’", hellip: "…", ndash: "–", mdash: "—", deg: "°", pi: "π", euro: "€", pound: "£", copy: "©", reg: "®", shy: "", times: "×", frac12: "½", middot: "·", iexcl: "¡", iquest: "¿", Delta: "Δ", sup2: "²" }
function decode(s) {
    return String(s).replace(/&(#x?[0-9a-fA-F]+|[a-zA-Z0-9]+);/g, function(m, e) {
        if (e.charAt(0) === "#") { var n = e.charAt(1).toLowerCase() === "x" ? parseInt(e.slice(2), 16) : parseInt(e.slice(1), 10); return isNaN(n) ? m : String.fromCodePoint(n) }
        return ent[e] !== undefined ? ent[e] : m
    })
}
function shuffle(a, rnd) { a = a.slice(); for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), t = a[i]; a[i] = a[j]; a[j] = t } return a }
// question object: { cat, q, opts: [4 strings], ans: index }
function make(cat, q, correct, wrong, rnd) {
    var o = shuffle([correct].concat(wrong), rnd)
    return { cat: cat, q: q, opts: o, ans: o.indexOf(correct) }
}
function offline(cat, n, rnd) {
    var pool = bank.filter(function(b) { return cat === "Mixed" || b[0] === cat })
    return shuffle(pool, rnd).slice(0, n).map(function(b) { return make(b[0], b[1], b[2], b.slice(3), rnd) })
}
function fromApi(json, rnd) {
    if (!json || json.response_code !== 0 || !json.results || !json.results.length) return null
    return json.results.map(function(r) {
        return make(decode(r.category).replace(/^[^:]+: /, ""), decode(r.question), decode(r.correct_answer), r.incorrect_answers.map(decode), rnd)
    })
}

// 50/50: indices of two wrong options to strike out. q = {opts, ans}.
function fifty(q, rnd) {
    var wrong = []
    for (var i = 0; i < q.opts.length; i++) if (i !== q.ans) wrong.push(i)
    return shuffle(wrong, rnd).slice(0, 2).sort()
}

if (typeof module !== "undefined") module.exports = { bank: bank, make: make, offline: offline, fifty: fifty }
