.pragma library
// [name, period, diet, length in metres (approx.), where found, fun fact, is a dinosaur (1) or not (0)]
var ROWS = [
["Tyrannosaurus", "Cretaceous", "Carnivore", 12.3, "Western North America", "Its teeth could be up to about 30 cm long, including the root.", 1],
["Triceratops", "Cretaceous", "Herbivore", 9, "Western North America", "Had a bony frill, three facial horns and hundreds of teeth in its jaws.", 1],
["Stegosaurus", "Jurassic", "Herbivore", 9, "Western USA, Portugal", "Its tail spikes were probably used for defence.", 1],
["Brachiosaurus", "Jurassic", "Herbivore", 22, "Western North America", "Its front legs were longer than its back legs, giving it a giraffe-like pose.", 1],
["Diplodocus", "Jurassic", "Herbivore", 26, "Western North America", "Its very long tail may have been used to make loud cracks.", 1],
["Argentinosaurus", "Cretaceous", "Herbivore", 30, "Argentina", "One of the largest land animals ever; estimates of its mass reach about 70 tonnes.", 1],
["Velociraptor", "Cretaceous", "Carnivore", 2, "Mongolia", "Was feathered and about the size of a turkey.", 1],
["Spinosaurus", "Cretaceous", "Piscivore", 15, "North Africa", "Had a tall sail on its back, and probably hunted fish in rivers.", 1],
["Allosaurus", "Jurassic", "Carnivore", 9.7, "Western North America", "A large predator whose skeletons are common in the Morrison Formation.", 1],
["Giganotosaurus", "Cretaceous", "Carnivore", 12.5, "Argentina", "Possibly the largest known land predator, rivalling T. rex.", 1],
["Ankylosaurus", "Cretaceous", "Herbivore", 6.2, "Western North America", "Bony armour covered its body, and its tail ended in a heavy club.", 1],
["Parasaurolophus", "Cretaceous", "Herbivore", 9.5, "Western North America", "Had a long hollow crest that probably made sounds.", 1],
["Pachycephalosaurus", "Cretaceous", "Herbivore", 4.5, "Western North America", "Had a thick, dome-shaped skull, possibly used in head-to-head contests.", 1],
["Iguanodon", "Cretaceous", "Herbivore", 10, "Europe", "One of the first dinosaurs to be named, in 1825.", 1],
["Corythosaurus", "Cretaceous", "Herbivore", 9.5, "Western North America", "Its helmet-like crest contained nasal passages, possibly used for sound.", 1],
["Maiasaura", "Cretaceous", "Herbivore", 9, "Montana, USA", "Nesting colonies suggest parents looked after their young.", 1],
["Compsognathus", "Jurassic", "Carnivore", 1, "Germany and France", "Small and fast, about the size of a chicken.", 1],
["Coelophysis", "Triassic", "Carnivore", 3, "New Mexico, USA", "Hundreds of skeletons were found together at Ghost Ranch.", 1],
["Herrerasaurus", "Triassic", "Carnivore", 4, "Argentina", "One of the earliest known dinosaurs, about 230 million years old.", 1],
["Plateosaurus", "Triassic", "Herbivore", 8, "Germany and Switzerland", "An early big dinosaur that could walk on two legs or on four.", 1],
["Eoraptor", "Triassic", "Omnivore", 1, "Argentina", "A small, early dinosaur from about 231 million years ago.", 1],
["Dilophosaurus", "Jurassic", "Carnivore", 7, "Arizona, USA", "The frill and venom from the films are fiction; the real animal had two low crests.", 1],
["Gallimimus", "Cretaceous", "Omnivore", 6, "Mongolia", "Ostrich-like, it may have eaten plants, insects and small animals.", 1],
["Therizinosaurus", "Cretaceous", "Herbivore", 10, "Mongolia", "Its hand claws were nearly a metre long.", 1],
["Oviraptor", "Cretaceous", "Omnivore", 2, "Mongolia", "Named 'egg thief', but later found sitting on its own eggs.", 1],
["Carnotaurus", "Cretaceous", "Carnivore", 8, "Argentina", "Had horns above its eyes and very short arms.", 1],
["Utahraptor", "Cretaceous", "Carnivore", 6, "Utah, USA", "The largest known raptor, with a large sickle claw on each foot.", 1],
["Deinonychus", "Cretaceous", "Carnivore", 3.4, "Montana and Wyoming, USA", "Its sickle claw helped shape the modern idea of fast, bird-like hunters.", 1],
["Microraptor", "Cretaceous", "Carnivore", 0.8, "China", "Had four wings, with feathers on its arms and legs; it could probably glide.", 1],
["Archaeopteryx", "Jurassic", "Carnivore", 0.5, "Germany", "Had feathers and wings, but also teeth and a bony tail: a link to birds.", 1],
["Pterodactylus", "Jurassic", "Piscivore", 0.5, "Germany", "A flying reptile (pterosaur), not a dinosaur, with a wingspan of about a metre.", 0],
["Quetzalcoatlus", "Cretaceous", "Carnivore", 5, "Texas, USA", "A pterosaur with a wingspan of about 10 metres, among the largest flying animals.", 0],
["Dimetrodon", "Permian", "Carnivore", 3.5, "North America", "Not a dinosaur: its sail may have helped control its body temperature.", 0],
["Ichthyosaurus", "Jurassic", "Carnivore", 2.5, "England", "A marine reptile, not a dinosaur, that gave birth to live young.", 0],
["Plesiosaurus", "Jurassic", "Carnivore", 4.5, "England", "A marine reptile, not a dinosaur, with a long neck and four paddle-like flippers.", 0],
["Mosasaurus", "Cretaceous", "Carnivore", 14, "Netherlands and USA", "A giant marine lizard, not a dinosaur; its closest living relatives are monitor lizards and snakes.", 0],
["Edmontosaurus", "Cretaceous", "Herbivore", 12, "Western North America", "Had hundreds of small teeth and may have travelled in large herds.", 1],
["Hadrosaurus", "Cretaceous", "Herbivore", 8, "New Jersey, USA", "Among the first dinosaurs named from North America, in 1858.", 1],
["Protoceratops", "Cretaceous", "Herbivore", 2, "Mongolia", "A famous fossil shows a Velociraptor locked in combat with one.", 1],
["Psittacosaurus", "Cretaceous", "Herbivore", 2, "China", "Had a parrot-like beak, and many fossils preserve skin impressions.", 1],
["Baryonyx", "Cretaceous", "Piscivore", 10, "England", "Its stomach contained fish scales, showing it ate fish.", 1],
["Ouranosaurus", "Cretaceous", "Herbivore", 7, "Niger", "Had a sail on its back and cheek pouches to store food.", 1],
["Kentrosaurus", "Jurassic", "Herbivore", 4.5, "Tanzania", "A spiky stegosaur relative with long spines along its back and tail.", 1],
["Scelidosaurus", "Jurassic", "Herbivore", 4, "England", "An early armoured dinosaur, one of the best known of its time.", 1],
["Mamenchisaurus", "Jurassic", "Herbivore", 25, "China", "Had one of the longest necks of any animal, over 10 metres.", 1],
["Supersaurus", "Jurassic", "Herbivore", 33, "Colorado, USA", "Among the longest dinosaurs known, though much of it is known from few bones.", 1],
["Sinornithosaurus", "Cretaceous", "Carnivore", 1, "China", "Grooves in its teeth may have carried venom.", 1],
["Troodon", "Cretaceous", "Omnivore", 2.5, "Western North America", "Had large eyes and one of the largest brains for its body size among dinosaurs.", 1],
["Gigantoraptor", "Cretaceous", "Omnivore", 8, "China", "A huge bird-like dinosaur, estimated at around 1.4 tonnes.", 1],
["Ceratosaurus", "Jurassic", "Carnivore", 6, "Western North America", "Had a horn on its snout and a row of small horns along its back.", 1],
["Camarasaurus", "Jurassic", "Herbivore", 18, "Western North America", "One of the most common long-necked dinosaurs in the Morrison Formation.", 1],
["Torosaurus", "Cretaceous", "Herbivore", 7.6, "Western North America", "Had a huge frill with two large holes in it.", 1],
["Pentaceratops", "Cretaceous", "Herbivore", 7, "New Mexico, USA", "Its name means 'five-horned face'.", 1],
["Patagotitan", "Cretaceous", "Herbivore", 37, "Argentina", "Estimated at about 37 metres and 69 tonnes, among the largest land animals known.", 1],
["Mapusaurus", "Cretaceous", "Carnivore", 12, "Argentina", "A bone bed of many individuals suggests it may have hunted in groups.", 1],
["Bambiraptor", "Cretaceous", "Carnivore", 1, "Montana, USA", "Named after Bambi because of its youthful look.", 1],
["Hesperornis", "Cretaceous", "Piscivore", 1.8, "Kansas, USA", "A flightless, diving bird that swam with powerful legs.", 1],
["Ichthyornis", "Cretaceous", "Piscivore", 0.3, "Kansas, USA", "A toothed, tern-like seabird that could fly.", 1],
["Sinosauropteryx", "Cretaceous", "Carnivore", 0.9, "China", "The first non-bird dinosaur found with fossil fuzz that looked like primitive feathers.", 1],
["Lystrosaurus", "Triassic", "Herbivore", 1, "South Africa and Antarctica", "A plant-eater that survived the end-Permian extinction and spread widely. Not a dinosaur.", 0]
];

var HUMAN = 1.7;
// t: "Triassic"
// t: "Jurassic"
// t: "Cretaceous"
// t: "Permian"
var PERIODS = ["Triassic", "Jurassic", "Cretaceous", "Permian"];
// t: "Carnivore"
// t: "Herbivore"
// t: "Omnivore"
// t: "Piscivore"
var DIETS = ["Carnivore", "Herbivore", "Omnivore", "Piscivore"];

function build() {
    return ROWS.map(function (r) {
        return { n: r[0], per: r[1], diet: r[2], len: r[3], where: r[4], fact: r[5], dino: r[6] === 1 };
    });
}

function filterBy(list, f) {
    if (f === "all") return list;
    if (f === "other") return list.filter(function (d) { return !d.dino; });
    return list.filter(function (d) { return d.per === f; });
}

// Multiple-choice quiz. Kinds rotate: 0 period, 1 diet, 2 which is longer.
function makeQuiz(list, n, rnd) {
    var out = [], guard = 0;
    while (out.length < n && guard++ < 5000) {
        var kind = out.length % 3, d = list[Math.floor(rnd() * list.length)], q, opts, ans;
        var shuffle = function (a) { for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t; } return a; };
        // t: "When did %1 live?"
        // t: "What did %1 eat?"
        // t: "Which was longer?"
        if (kind === 0) {
            q = "When did " + d.n + " live?";
            opts = PERIODS.slice(); ans = d.per;
        } else if (kind === 1) {
            q = "What did " + d.n + " eat?";
            opts = DIETS.slice(); ans = d.diet;
        } else {
            var e = list[Math.floor(rnd() * list.length)];
            if (e.n === d.n || e.len === d.len) continue;
            q = "Which was longer?";
            opts = [d.n, e.n]; ans = d.len > e.len ? d.n : e.n;
        }
        var labels = opts.slice();
        shuffle(labels);
        out.push({ q: q, opts: labels, ans: labels.indexOf(ans) });
    }
    return out;
}

function ratio(len) { return (len / HUMAN).toFixed(len / HUMAN >= 10 ? 0 : 1); }
