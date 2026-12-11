.pragma library
// Z|Symbol|Name|mass|category|discovery|fun fact
// categories: ak alkali metal, ae alkaline earth, tm transition metal, pt post-transition metal,
// mt metalloid, nm reactive nonmetal, ng noble gas, la lanthanide, ac actinide, un unknown properties
var RAW = [
"1|H|Hydrogen|1.008|nm|1766, Henry Cavendish|The most abundant element in the universe. About 75% of all normal matter is hydrogen, and the Sun fuses 600 million tonnes of it every second.",
"2|He|Helium|4.0026|ng|1868, Janssen and Lockyer (Sun); 1895, Ramsay (Earth)|Seen in the Sun before it was found on Earth, hence the name from Helios. It never freezes at normal pressure, even near absolute zero.",
"3|Li|Lithium|6.94|ak|1817, Johan Arfwedson|The lightest metal: it floats on water and even on oil. It powers your phone battery.",
"4|Be|Beryllium|9.0122|ae|1798, Louis Vauquelin|Emeralds and aquamarines are beryllium minerals. The metal is stiff, light and transparent to X-rays.",
"5|B|Boron|10.81|mt|1808, Gay-Lussac, Thenard and Davy|Borax has been used since antiquity. Boron makes heat-proof glass and is added to steel as neutron absorber.",
"6|C|Carbon|12.011|nm|Known since antiquity|The backbone of all known life. Diamond and graphite are both pure carbon, differing only in how the atoms connect.",
"7|N|Nitrogen|14.007|nm|1772, Daniel Rutherford|Makes up 78% of the air you breathe. Liquid nitrogen boils at -196 C and is used to flash-freeze food.",
"8|O|Oxygen|15.999|nm|1774, Priestley and Scheele|Over 20% of the air and about half the mass of Earth's crust. Liquid oxygen is pale blue and magnetic.",
"9|F|Fluorine|18.998|nm|1886, Henri Moissan|The most reactive of all elements. Moissan's isolation of it won him the 1906 Nobel Prize. It is in toothpaste as fluoride.",
"10|Ne|Neon|20.180|ng|1898, Ramsay and Travers|Neon signs glow red-orange. Only a few elements glow like this because they are so inert that the gas stays pure.",
"11|Na|Sodium|22.990|ak|1807, Humphry Davy|Soft enough to cut with a butter knife and explosive in water. Together with chlorine it makes table salt.",
"12|Mg|Magnesium|24.305|ae|1755, Joseph Black (recognised); 1808, Davy (isolated)|Burns with a blinding white flame. Chlorophyll, the green of plants, has a magnesium atom at its centre.",
"13|Al|Aluminium|26.982|pt|1825, Hans Christian Oersted|Once rarer than gold: Napoleon III served his guests on aluminium plates. Today it is the most common metal in the crust.",
"14|Si|Silicon|28.085|mt|1824, Jons Jacob Berzelius|Sand is silicon dioxide. Ultra-pure silicon is the heart of every computer chip.",
"15|P|Phosphorus|30.974|nm|1669, Hennig Brand|Discovered by boiling down about 1,200 litres of urine. White phosphorus glows in the dark and ignites in air.",
"16|S|Sulfur|32.06|nm|Known since antiquity|Called brimstone in the Bible. The smell of rotten eggs is sulfur compounds; the smell of an onion also involves sulfur.",
"17|Cl|Chlorine|35.45|nm|1774, Carl Wilhelm Scheele|A poisonous green gas that also keeps swimming pools safe. Table salt is half chlorine by mass.",
"18|Ar|Argon|39.948|ng|1894, Rayleigh and Ramsay|The third most abundant gas in air (almost 1%). Its name means 'lazy' in Greek because it will not react.",
"19|K|Potassium|39.098|ak|1807, Humphry Davy|Bananas contain potassium, including a tiny trace of radioactive K-40. Reacts violently with water, with a lilac flame.",
"20|Ca|Calcium|40.078|ae|1808, Humphry Davy|The most abundant metal in the human body, mostly in bones and teeth. Chalk, marble and limestone are calcium carbonate.",
"21|Sc|Scandium|44.956|tm|1879, Lars Nilson|Predicted by Mendeleev as 'eka-boron' before anyone had seen it. Used in aluminium alloy for bike frames and stadium lights.",
"22|Ti|Titanium|47.867|tm|1791, William Gregor|As strong as steel but 45% lighter, and not rejected by the body, so it is used for hip implants.",
"23|V|Vanadium|50.942|tm|1801, Andres del Rio; 1830, Nils Sefstrom|Named after the Norse goddess Vanadis for its many colourful compounds. Makes steel tough in tools and springs.",
"24|Cr|Chromium|51.996|tm|1797, Louis Vauquelin|Gives rubies their red and emeralds their green. Chrome plating is a thin layer of it, and stainless steel contains it.",
"25|Mn|Manganese|54.938|tm|1774, Johan Gahn|Essential for life in tiny amounts and for steel in large ones: about 90% of manganese goes into steelmaking.",
"26|Fe|Iron|55.845|tm|Known since antiquity|The core of Earth is mostly iron. The red of your blood and of Mars comes from iron compounds.",
"27|Co|Cobalt|58.933|tm|1735, Georg Brandt|Cobalt blue pigment has coloured pottery and glass for thousands of years. It is the centre of vitamin B12.",
"28|Ni|Nickel|58.693|tm|1751, Axel Cronstedt|Named after the German word for 'devil's copper' because miners could not smelt copper from it. Used in coins.",
"29|Cu|Copper|63.546|tm|Known since antiquity|One of the first metals used by people. The Statue of Liberty is copper, green now from a layer of patina.",
"30|Zn|Zinc|65.38|tm|1746, Andreas Marggraf|Coats steel to stop rust (galvanising). Alloyed with copper it makes brass. Your body needs it for the immune system.",
"31|Ga|Gallium|69.723|pt|1875, Paul-Emile Lecoq de Boisbaudran|Melts at 29.8 C, so a lump will melt in your hand. A gallium spoon dissolves in hot tea.",
"32|Ge|Germanium|72.630|mt|1886, Clemens Winkler|Mendeleev predicted it as eka-silicon. The first transistor in 1947 was made of germanium.",
"33|As|Arsenic|74.922|mt|Known since antiquity (isolated c.1250, Albertus Magnus)|The classic poison of history, yet also a medicine. Some modern semiconductors and LEDs use gallium arsenide.",
"34|Se|Selenium|78.971|nm|1817, Berzelius and Gahn|Named after Selene, the Moon. Brazil nuts are famously rich in it. Its electrical resistance changes with light.",
"35|Br|Bromine|79.904|nm|1826, Antoine Balard|One of only two elements that are liquid at room temperature (the other is mercury). A dark red-brown liquid with a harsh smell.",
"36|Kr|Krypton|83.798|ng|1898, Ramsay and Travers|Named for 'hidden'. From 1960 to 1983 the metre was defined by the orange light of krypton-86.",
"37|Rb|Rubidium|85.468|ak|1861, Bunsen and Kirchhoff|Found with a spectroscope by its two red lines, hence the name from 'ruby red'. Used in extremely precise atomic clocks.",
"38|Sr|Strontium|87.62|ae|1790, Adair Crawford|Gives fireworks their deep red. Named after the Scottish village of Strontian.",
"39|Y|Yttrium|88.906|tm|1794, Johan Gadolin|Named after the Swedish village Ytterby, which also gave names to terbium, erbium and ytterbium. Used in red phosphors and lasers.",
"40|Zr|Zirconium|91.224|tm|1789, Martin Klaproth|Barely absorbs neutrons, so nuclear fuel rods are clad in it. Cubic zirconia is a diamond lookalike.",
"41|Nb|Niobium|92.906|tm|1801, Charles Hatchett|Named after Niobe of Greek myth. Superconducting magnets in MRI scanners and the LHC use niobium alloys.",
"42|Mo|Molybdenum|95.95|tm|1778, Carl Scheele|Its melting point is 2,623 C. Added to steel for gun barrels and engines, and a key enzyme in plants needs it.",
"43|Tc|Technetium|98|tm|1937, Perrier and Segre|The first artificially made element. It has no stable isotopes; medical scans use it in millions of procedures a year.",
"44|Ru|Ruthenium|101.07|tm|1844, Karl Ernst Claus|Named for Ruthenia (Russia). A hard platinum-group metal used in electrical contacts and pen nibs.",
"45|Rh|Rhodium|102.91|tm|1803, William Wollaston|Among the rarest and most expensive metals. It cleans car exhaust in catalytic converters and plates jewellery.",
"46|Pd|Palladium|106.42|tm|1803, William Wollaston|Can soak up 900 times its own volume of hydrogen. Another catalytic converter metal, named after the asteroid Pallas.",
"47|Ag|Silver|107.87|tm|Known since antiquity|The best conductor of electricity and heat of all metals. Its symbol comes from the Latin argentum.",
"48|Cd|Cadmium|112.41|tm|1817, Friedrich Stromeyer|A soft blue-white metal used in rechargeable batteries. Toxic, and its bright yellow compound was a painter's favourite.",
"49|In|Indium|114.82|pt|1863, Reich and Richter|Named for its indigo spectral line. A bar of it 'cries' with a squeaking sound when bent. Touch screens use indium tin oxide.",
"50|Sn|Tin|118.71|pt|Known since antiquity|Mixed with copper it gave the Bronze Age its name. Its symbol Sn is from Latin stannum. Tin cans are really steel with a tin coat.",
"51|Sb|Antimony|121.76|mt|Known since antiquity|Used in kohl, the black eye makeup of ancient Egypt. Its symbol Sb comes from stibium.",
"52|Te|Tellurium|127.60|mt|1782, Franz-Joseph Muller|Named after Earth (Tellus) yet one of the rarest stable elements in the crust. Used in solar panels.",
"53|I|Iodine|126.90|nm|1811, Bernard Courtois|Courtois found violet vapour rising from seaweed ash. Your thyroid needs it, which is why salt is often iodised.",
"54|Xe|Xenon|131.29|ng|1898, Ramsay and Travers|Xenon headlights and ion thrusters for spacecraft use it. Despite being 'noble', it can form compounds.",
"55|Cs|Caesium|132.91|ak|1860, Bunsen and Kirchhoff|The second is defined by the vibrations of a caesium atom. It melts at 28.5 C, just above room temperature.",
"56|Ba|Barium|137.33|ae|1808, Humphry Davy|Patients drink a 'barium meal' to make the gut show up on X-rays. Fireworks use it for green.",
"57|La|Lanthanum|138.91|la|1839, Carl Mosander|Its name means 'to lie hidden'. Used in camera lenses and in hybrid car batteries.",
"58|Ce|Cerium|140.12|la|1803, Berzelius, Hisinger and Klaproth|The most abundant rare earth. A cerium alloy makes the sparks in lighter flints.",
"59|Pr|Praseodymium|140.91|la|1885, Carl Auer von Welsbach|Gives glass and enamel a yellow-green colour. Name means 'green twin'.",
"60|Nd|Neodymium|144.24|la|1885, Carl Auer von Welsbach|Neodymium magnets are the strongest permanent magnets and are in headphones and wind turbines.",
"61|Pm|Promethium|145|la|1945, Marinsky, Glendenin and Coryell|All its isotopes are radioactive. Named after Prometheus, who stole fire from the gods.",
"62|Sm|Samarium|150.36|la|1879, Lecoq de Boisbaudran|The first element named after a person indirectly, via the mineral samarskite. Used in strong magnets.",
"63|Eu|Europium|151.96|la|1901, Eugene Demarcay|Makes the red in old TVs and the anti-forgery glow on euro banknotes.",
"64|Gd|Gadolinium|157.25|la|1880, Jean de Marignac|Used as a contrast agent in MRI scans. Named after the chemist Johan Gadolin.",
"65|Tb|Terbium|158.93|la|1843, Carl Mosander|Gives green light in fluorescent lamps and screens. Named after the Swedish village Ytterby.",
"66|Dy|Dysprosium|162.50|la|1886, Lecoq de Boisbaudran|The name means 'hard to get'. Added to neodymium magnets so they work when hot.",
"67|Ho|Holmium|164.93|la|1878, Marc Delafontaine; Per Cleve|Has the highest magnetic strength of any element. Named after Stockholm.",
"68|Er|Erbium|167.26|la|1843, Carl Mosander|Amplifies light in the optical fibres that carry the internet across oceans.",
"69|Tm|Thulium|168.93|la|1879, Per Teodor Cleve|The rarest of the stable lanthanides. Named after Thule, the ancient name for Scandinavia.",
"70|Yb|Ytterbium|173.05|la|1878, Jean de Marignac|Used in the world's most accurate atomic clocks. Fourth element named for Ytterby.",
"71|Lu|Lutetium|174.97|la|1907, Urbain, Welsbach and James|Named after Lutetia, the Roman name of Paris. One of the densest and hardest of the rare earths.",
"72|Hf|Hafnium|178.49|tm|1923, Coster and de Hevesy|Named after Copenhagen (Hafnia). Used in control rods of nuclear submarines and in chips.",
"73|Ta|Tantalum|180.95|tm|1802, Anders Ekeberg|Named after Tantalus, doomed to reach but never grasp, as the metal would not dissolve in acid. In every phone.",
"74|W|Tungsten|183.84|tm|1783, Juan and Fausto Elhuyar|Has the highest melting point of all metals (3,422 C), so it was used in light bulb filaments. Symbol W is from wolfram.",
"75|Re|Rhenium|186.21|tm|1925, Noddack, Tacke and Berg|The last stable element to be discovered. Jet engine turbine blades use it.",
"76|Os|Osmium|190.23|tm|1803, Smithson Tennant|The densest naturally occurring element: a litre would weigh 22.6 kg.",
"77|Ir|Iridium|192.22|tm|1803, Smithson Tennant|A layer rich in iridium marks the asteroid that ended the dinosaurs 66 million years ago.",
"78|Pt|Platinum|195.08|tm|1735, Antonio de Ulloa|Rarer than gold. A great catalyst, and used in jewellery, chemotherapy drugs and car exhaust systems.",
"79|Au|Gold|196.97|tm|Known since antiquity|All the gold ever mined would fit in about three Olympic swimming pools. It was forged in neutron-star collisions.",
"80|Hg|Mercury|200.59|tm|Known since antiquity|The only metal that is liquid at room temperature. Its symbol Hg comes from the Latin hydrargyrum, 'liquid silver'.",
"81|Tl|Thallium|204.38|pt|1861, William Crookes|Its name comes from the Greek for 'green twig' for its bright green spectral line. A notorious poison.",
"82|Pb|Lead|207.2|pt|Known since antiquity|Romans used it for pipes, so the word plumber comes from the Latin plumbum. It is now being phased out because it is toxic.",
"83|Bi|Bismuth|208.98|pt|c.1500 (distinguished 1753, Claude Geoffroy)|Almost non-toxic for a heavy metal. Lab-grown crystals form beautiful rainbow stair-step shapes.",
"84|Po|Polonium|209|mt|1898, Marie and Pierre Curie|Named after Marie Curie's homeland Poland. Extremely radioactive.",
"85|At|Astatine|210|mt|1940, Corson, MacKenzie and Segre|The rarest naturally occurring element: less than a gram exists in the Earth's crust at any moment.",
"86|Rn|Radon|222|ng|1900, Friedrich Dorn|A radioactive gas that seeps from the ground into basements. Houses in some regions need radon testing.",
"87|Fr|Francium|223|ak|1939, Marguerite Perey|Very unstable: its longest-lived isotope lasts only 22 minutes. Named after France.",
"88|Ra|Radium|226|ae|1898, Marie and Pierre Curie|Glows faintly blue-green. Once used in glow-in-the-dark watch paint with tragic effects on dial painters.",
"89|Ac|Actinium|227|ac|1899, Andre-Louis Debierne|Glows blue in the dark from its radioactivity. Heads the actinide series.",
"90|Th|Thorium|232.04|ac|1829, Jons Jacob Berzelius|Named after Thor. Three to four times more abundant than uranium and studied as a nuclear fuel.",
"91|Pa|Protactinium|231.04|ac|1913, Fajans and Gohring; 1917, Hahn and Meitner|One of the rarest and most expensive naturally occurring elements.",
"92|U|Uranium|238.03|ac|1789, Martin Klaproth|Named after the planet Uranus. A single kilo of uranium-235 can release as much energy as about 3 million kg of coal.",
"93|Np|Neptunium|237|ac|1940, McMillan and Abelson|The first transuranium element. Named after Neptune.",
"94|Pu|Plutonium|244|ac|1940, Seaborg, McMillan, Kennedy and Wahl|Named after Pluto. Warm to the touch from its own radioactivity, and used to power space probes like Voyager.",
"95|Am|Americium|243|ac|1944, Glenn Seaborg and team|A tiny amount of americium-241 sits inside most smoke detectors.",
"96|Cm|Curium|247|ac|1944, Glenn Seaborg and team|Named after Marie and Pierre Curie.",
"97|Bk|Berkelium|247|ac|1949, Berkeley team|Named after Berkeley, California, where it was first made.",
"98|Cf|Californium|251|ac|1950, Berkeley team|One of the most expensive substances: a gram costs millions. A strong neutron source.",
"99|Es|Einsteinium|252|ac|1952, found in the debris of the first hydrogen bomb|Named after Albert Einstein.",
"100|Fm|Fermium|257|ac|1952, found in the debris of the first hydrogen bomb|Named after Enrico Fermi.",
"101|Md|Mendelevium|258|ac|1955, Ghiorso and team|Named after Dmitri Mendeleev, who devised the periodic table.",
"102|No|Nobelium|259|ac|1958, Berkeley team|Named after Alfred Nobel, founder of the Nobel Prizes.",
"103|Lr|Lawrencium|266|ac|1961, Berkeley team|Named after Ernest Lawrence, inventor of the cyclotron.",
"104|Rf|Rutherfordium|267|tm|1969, Dubna and Berkeley teams|Named after Ernest Rutherford, the father of nuclear physics.",
"105|Db|Dubnium|268|tm|1968, Dubna team|Named after the Russian town of Dubna.",
"106|Sg|Seaborgium|269|tm|1974, Berkeley team|Named after Glenn Seaborg, the first person to have an element named after him while still alive.",
"107|Bh|Bohrium|270|tm|1981, Darmstadt team|Named after physicist Niels Bohr.",
"108|Hs|Hassium|277|tm|1984, Darmstadt team|Named after the German state of Hesse (Latin Hassia).",
"109|Mt|Meitnerium|278|un|1982, Darmstadt team|Named after Lise Meitner, who helped discover nuclear fission.",
"110|Ds|Darmstadtium|281|un|1994, Darmstadt team|Named after the German city where it was made.",
"111|Rg|Roentgenium|282|un|1994, Darmstadt team|Named after Wilhelm Rontgen, who discovered X-rays.",
"112|Cn|Copernicium|285|un|1996, Darmstadt team|Named after Nicolaus Copernicus.",
"113|Nh|Nihonium|286|un|2004, RIKEN team, Japan|The first element discovered in Asia. Nihon is Japanese for Japan.",
"114|Fl|Flerovium|289|un|1999, Dubna team|Named after the Flerov Laboratory in Dubna.",
"115|Mc|Moscovium|290|un|2003, Dubna and Livermore teams|Named after the Moscow region.",
"116|Lv|Livermorium|293|un|2000, Dubna and Livermore teams|Named after Lawrence Livermore National Laboratory.",
"117|Ts|Tennessine|294|un|2010, Dubna, Oak Ridge and Livermore teams|Named after Tennessee, home of Oak Ridge National Laboratory.",
"118|Og|Oganesson|294|un|2002, Dubna and Livermore teams|The heaviest element known, named after Yuri Oganessian. Only a handful of atoms have ever been made."
];

// category names, phases and group labels are shown via root.t() in PeriodicTable.qml:
// t: "Alkali metal"  // t: "Alkaline earth metal"  // t: "Transition metal"  // t: "Post-transition metal"  // t: "Metalloid"
// t: "Reactive nonmetal"  // t: "Noble gas"  // t: "Lanthanide"  // t: "Actinide"  // t: "Unknown properties"
// t: "Gas"  // t: "Liquid"  // t: "Solid"  // t: "Unknown (probably solid)"
// t: "Lanthanide series (f-block)"  // t: "Actinide series (f-block)"  // t: "3 (shown in f-block row)"
var CATS = {
    ak: { name: "Alkali metal", col: "#f7d0d2" },
    ae: { name: "Alkaline earth metal", col: "#fbe8bf" },
    tm: { name: "Transition metal", col: "#d3e3f8" },
    pt: { name: "Post-transition metal", col: "#d6eedc" },
    mt: { name: "Metalloid", col: "#e3dcf2" },
    nm: { name: "Reactive nonmetal", col: "#fdf3b8" },
    ng: { name: "Noble gas", col: "#cdeeee" },
    la: { name: "Lanthanide", col: "#f5d9ec" },
    ac: { name: "Actinide", col: "#f3d3bd" },
    un: { name: "Unknown properties", col: "#e4e4e4" }
};
var CAT_ORDER = ["ak", "ae", "tm", "pt", "mt", "nm", "ng", "la", "ac", "un"];

var GASES = [1, 2, 7, 8, 9, 10, 17, 18, 36, 54, 86];
var LIQUIDS = [35, 80];

var els = null;
// column (1..18) and row (1..9) in the standard layout; rows 8, 9 are the f-block strip
function place(z) {
    if (z === 1) return { col: 1, row: 1 };
    if (z === 2) return { col: 18, row: 1 };
    if (z <= 4) return { col: z - 2, row: 2 };
    if (z <= 10) return { col: z + 8, row: 2 };
    if (z <= 12) return { col: z - 10, row: 3 };
    if (z <= 18) return { col: z, row: 3 };
    if (z <= 36) return { col: z - 18, row: 4 };
    if (z <= 54) return { col: z - 36, row: 5 };
    if (z <= 56) return { col: z - 54, row: 6 };
    if (z <= 71) return { col: z - 54 + 0 - 0, row: 8, f: true };
    if (z <= 86) return { col: z - 68, row: 6 };
    if (z <= 88) return { col: z - 86, row: 7 };
    if (z <= 103) return { col: z - 86, row: 9, f: true };
    return { col: z - 100, row: 7 };
}
function table() {
    if (els) return els;
    els = RAW.map(function (r) {
        var p = r.split("|"), z = parseInt(p[0]), pl = place(z), grp = 0, per = 0;
        var cell = { z: z, sym: p[1], name: p[2], mass: p[3], cat: p[4], disc: p[5], fact: p[6] };
        if (pl.f) { cell.col = z <= 71 ? z - 57 + 3 : z - 89 + 3; cell.row = pl.row; cell.group = 0; cell.period = z <= 71 ? 6 : 7 }
        else { cell.col = pl.col; cell.row = pl.row; cell.group = pl.col; cell.period = pl.row }
        cell.phase = GASES.indexOf(z) >= 0 ? "Gas" : (LIQUIDS.indexOf(z) >= 0 ? "Liquid" : (z >= 104 ? "Unknown (probably solid)" : "Solid"));
        cell.groupText = cell.group === 0 ? (z <= 71 ? "Lanthanide series (f-block)" : "Actinide series (f-block)") : "Group " + cell.group;
        return cell;
    });
    // Lu and Lr sit in group 3 in modern tables; keep them in the f strip but report group 3
    els[70].groupText = "Group 3 (shown in f-block row)"; els[102].groupText = "Group 3 (shown in f-block row)";
    return els;
}
