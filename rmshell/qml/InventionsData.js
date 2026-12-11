.pragma library
// [invention, inventor(s), year, category, story]
var ROWS = [
["Electric light bulb", "Thomas Edison", 1879, "Home", "Edison's carbon-filament lamp burned for over 1,200 hours in tests, making electric light practical for homes."],
["Refrigerator", "Jacob Perkins", 1834, "Home", "Perkins patented a vapour-compression refrigeration machine that used ether. The same principle still powers modern fridges."],
["Electric washing machine", "Alva Fisher", 1908, "Home", "Fisher built one of the first electric washing machines, for the Hurley Machine Company, in 1908."],
["Portable vacuum cleaner", "James Murray Spangler", 1907, "Home", "A janitor, Spangler built a portable electric sweeper from a fan, a box and a pillowcase. He sold the patent to William Hoover."],
["Dishwasher", "Josephine Cochrane", 1886, "Home", "Frustrated that servants chipped her good china, Cochrane patented a machine that sprayed water over dishes in a wire rack."],
["Microwave oven", "Percy Spencer", 1945, "Home", "While testing radar at Raytheon, Spencer noticed a chocolate bar melting in his pocket, and went on to develop the microwave oven."],
["Pop-up toaster", "Charles Strite", 1919, "Home", "Strite patented an automatic toaster that popped the bread up when it was done."],
["Friction match", "John Walker", 1826, "Home", "Chemist John Walker made the first friction matches, which were struck on sandpaper."],
["Modern zip fastener", "Gideon Sundback", 1913, "Home", "Sundback's 'hookless fastener' of 1913 had interlocking teeth, the basis of the modern zipper."],
["Safety pin", "Walter Hunt", 1849, "Home", "Hunt bent a single piece of wire into a safety pin in 1849. He sold the rights for about $400."],
["Practical sewing machine", "Elias Howe", 1846, "Home", "Howe's lockstitch machine, patented in 1846, used a needle with its eye near the point."],
["Electric thermostat", "Warren Johnson", 1883, "Home", "Johnson's 1883 room thermostat used a bimetal strip to switch heating on and off."],
["Air conditioner", "Willis Carrier", 1902, "Home", "Carrier designed an early air conditioning system in 1902 to control humidity at a printing plant."],
["Vacuum flask", "James Dewar", 1892, "Home", "Dewar's silvered glass flask, with a vacuum between its walls, kept liquids hot or cold. It was later sold as the Thermos."],
["Reel lawn mower", "Edwin Budding", 1830, "Home", "Budding adapted cutting tools used in textile mills to make the first practical lawn mower."],
["Pneumatic tyre", "John Boyd Dunlop", 1888, "Transport", "Dunlop made an air-filled rubber tyre for his son's tricycle in Belfast."],
["Steam locomotive", "Richard Trevithick", 1804, "Transport", "Trevithick's steam engine hauled iron and passengers along a tramway in Wales in 1804."],
["Commercial steamboat", "Robert Fulton", 1807, "Transport", "Fulton's Clermont sailed up the Hudson River in 1807, the first commercially successful steamboat."],
["Petrol-engined car", "Karl Benz", 1886, "Transport", "Benz patented the Motorwagen, a three-wheeled car with a petrol engine he designed himself."],
["Car assembly line", "Henry Ford", 1913, "Transport", "Ford's moving assembly line at Highland Park cut the time to build a Model T from over 12 hours to about 90 minutes."],
["Powered aeroplane", "Orville and Wilbur Wright", 1903, "Transport", "On 17 December 1903 the Wright Flyer made four flights at Kitty Hawk. The longest lasted 59 seconds."],
["Hot-air balloon", "Joseph and Etienne Montgolfier", 1783, "Transport", "Their balloons first carried a sheep, a duck and a rooster in 1783, and then people over Paris."],
["Practical helicopter", "Igor Sikorsky", 1939, "Transport", "Sikorsky's VS-300 made its first free flight in 1939, with a main rotor for lift and a small tail rotor for control."],
["Jet engine", "Frank Whittle", 1937, "Transport", "Whittle's first jet engine ran on a test bed in 1937. Hans von Ohain's jet flew in Germany in 1939."],
["Liquid-fuelled rocket", "Robert Goddard", 1926, "Transport", "On 16 March 1926 Goddard launched the first liquid-fuelled rocket, in a Massachusetts field. It flew for about 2.5 seconds."],
["Diesel engine", "Rudolf Diesel", 1897, "Transport", "Diesel's engine ignites fuel with the heat of compressed air instead of a spark. His first working engine ran in 1897."],
["Electric traffic light", "Lester Wire", 1914, "Transport", "Cleveland, Ohio, installed an electric traffic signal with red and green lights in 1914, designed by police officer Lester Wire."],
["Hovercraft", "Christopher Cockerell", 1955, "Transport", "Cockerell's hovercraft floats on a cushion of air. His first model was built from tin cans and a vacuum cleaner motor."],
["Three-point seatbelt", "Nils Bohlin", 1959, "Transport", "Volvo engineer Nils Bohlin designed the three-point seatbelt in 1959, and Volvo made the design free to other carmakers."],
["Standard shipping container", "Malcolm McLean", 1956, "Transport", "McLean's standard steel containers first went to sea in 1956, transforming global shipping."],
["Telephone", "Alexander Graham Bell", 1876, "Communication", "Bell was granted a patent in 1876 for transmitting speech electrically. His first words to his assistant were 'Mr Watson, come here'."],
["Electric telegraph", "Samuel Morse and Alfred Vail", 1837, "Communication", "Morse's telegraph sent electrical pulses along wires. By 1844 the first long-distance message ran from Washington to Baltimore."],
["Morse code", "Samuel Morse and Alfred Vail", 1838, "Communication", "Vail's refinements gave the most common letters the shortest codes; E became a single dot."],
["Radio", "Guglielmo Marconi", 1895, "Communication", "Marconi sent radio signals over a short distance in 1895, and in 1901 he sent one across the Atlantic."],
["Electronic television", "Philo Farnsworth", 1927, "Communication", "At 21, Farnsworth transmitted the first all-electronic television image in San Francisco in 1927."],
["Mobile phone", "Martin Cooper", 1973, "Communication", "Cooper, of Motorola, made the first public call on a handheld cellular phone in New York in 1973."],
["Networked email", "Ray Tomlinson", 1971, "Communication", "Tomlinson sent the first email between computers on a network, and chose the @ sign to separate the user name from the machine."],
["Movable-type printing press", "Johannes Gutenberg", 1440, "Communication", "Gutenberg's press used reusable metal letters, which made printing books in large numbers possible in Europe."],
["Typewriter", "Christopher Latham Sholes", 1868, "Communication", "Sholes patented a practical typewriter in 1868. Its key layout is the origin of the QWERTY keyboard."],
["Photograph", "Nicephore Niepce", 1826, "Communication", "Niepce captured the View from the Window at Le Gras on a bitumen-coated plate after an exposure of many hours."],
["Roll film camera", "George Eastman", 1889, "Communication", "Eastman's flexible roll film let amateurs take photographs with cheap cameras, including the Kodak."],
["Phonograph", "Thomas Edison", 1877, "Communication", "Edison recorded and played back sound on tinfoil in 1877, starting with the nursery rhyme 'Mary Had a Little Lamb'."],
["Cinematograph", "Auguste and Louis Lumiere", 1895, "Communication", "The Lumiere Cinematographe showed short films to paying audiences in Paris in December 1895."],
["Paper", "Cai Lun", 105, "Communication", "In 105 CE Cai Lun reported to the Chinese court a method of making paper from bark, hemp and rags."],
["Penny Black stamp", "Rowland Hill and the Post Office", 1840, "Communication", "Hill's postal reforms led to the Penny Black, the first adhesive postage stamp, issued in Britain."],
["Penicillin", "Alexander Fleming", 1928, "Health", "Fleming noticed a mould killing bacteria in a dish. Florey and Chain later developed it into a medicine in the 1940s."],
["Stethoscope", "Rene Laennec", 1816, "Health", "Laennec rolled up paper into a tube to listen to a patient's chest, inventing the stethoscope."],
["Vaccination", "Edward Jenner", 1796, "Health", "Jenner used cowpox material to protect a boy from smallpox in 1796. Smallpox was eventually wiped out worldwide in 1980."],
["Ether anaesthesia", "William Morton", 1846, "Health", "Morton's public demonstration in Boston in 1846 showed that ether could block pain during an operation."],
["X-ray", "Wilhelm Rontgen", 1895, "Health", "Rontgen discovered X-rays in 1895 and made an image of his wife's hand that showed her bones and ring."],
["Insulin treatment", "Frederick Banting and Charles Best", 1921, "Health", "In 1921 Banting and Best extracted insulin from animal pancreases and used it to treat a patient with diabetes."],
["Heart-lung machine", "John Gibbon", 1953, "Health", "Gibbon's machine took over the work of the heart and lungs during surgery, and was first used successfully in 1953."],
["Polio vaccine", "Jonas Salk", 1955, "Health", "Salk's inactivated polio vaccine was announced in 1955 and helped bring the disease close to extinction in the US."],
["Electrocardiogram (ECG)", "Willem Einthoven", 1901, "Health", "Einthoven's sensitive string galvanometer recorded the electrical activity of the heart. He won the Nobel Prize in 1924."],
["Clinical thermometer", "Thomas Allbutt", 1867, "Health", "Allbutt developed a short clinical thermometer that could read a body temperature in about five minutes."],
["Antiseptic surgery", "Joseph Lister", 1867, "Health", "Lister cleaned wounds and instruments with carbolic acid, sharply reducing deaths from infection after surgery."],
["Oral contraceptive pill", "Gregory Pincus and Min-Chueh Chang", 1960, "Health", "The first oral contraceptive was approved in the United States in 1960. Pincus led the team that developed it."],
["MRI scanner", "Paul Lauterbur", 1973, "Health", "Lauterbur produced the first magnetic resonance images, of two water-filled tubes, in 1973."],
["Dialysis machine", "Willem Kolff", 1943, "Health", "Kolff built a rotating-drum kidney machine in the Netherlands during the Second World War."],
["Single-lens microscope", "Antonie van Leeuwenhoek", 1676, "Science", "Leeuwenhoek's hand-made microscopes revealed bacteria and single-celled life for the first time."],
["Refracting telescope", "Hans Lippershey", 1608, "Science", "Lippershey applied for a patent on a telescope in 1608. Galileo improved the design the following year."],
["Barometer", "Evangelista Torricelli", 1643, "Science", "Torricelli filled a glass tube with mercury and found the column stood about 76 cm high, showing the weight of the air."],
["Periodic table", "Dmitri Mendeleev", 1869, "Science", "Mendeleev arranged the elements by atomic weight and left gaps for elements that were not yet discovered."],
["Dynamite", "Alfred Nobel", 1867, "Science", "Nobel mixed nitroglycerin with an absorbent material to make dynamite, a safer explosive to handle."],
["Lightning rod", "Benjamin Franklin", 1752, "Science", "Franklin's pointed metal rod, connected to the ground by a wire, carried lightning safely into the earth."],
["Electric battery", "Alessandro Volta", 1800, "Science", "Volta stacked zinc and copper discs separated by cloth soaked in brine, creating the first electric battery."],
["Electric motor", "Michael Faraday", 1821, "Science", "Faraday showed continuous rotation from electromagnetism in 1821, the principle behind the electric motor."],
["Radar", "Robert Watson-Watt", 1935, "Science", "Watson-Watt's team in Britain detected aircraft by their radio reflections in 1935, an early-warning system."],
["Nuclear reactor", "Enrico Fermi", 1942, "Science", "Fermi's Chicago Pile-1 achieved the first controlled, self-sustaining nuclear chain reaction on 2 December 1942."],
["Laser", "Theodore Maiman", 1960, "Science", "Maiman built the first working laser in 1960, using a ruby crystal."],
["Vulcanised rubber", "Charles Goodyear", 1839, "Science", "Goodyear found that heating rubber with sulphur made it stable and elastic."],
["Portland cement", "Joseph Aspdin", 1824, "Science", "Aspdin patented a cement made by heating ground limestone and clay, named after the stone of Portland."],
["Lithium-ion battery", "John Goodenough", 1980, "Science", "Goodenough's cathode work made the rechargeable lithium-ion battery practical. He shared the 2019 Nobel Prize in Chemistry."],
["Tin can", "Peter Durand", 1810, "Food", "Durand patented tin-plated iron cans for food in 1810, building on the food-preservation work of Nicolas Appert."],
["Pasteurisation", "Louis Pasteur", 1864, "Food", "Pasteur showed that gentle heating killed harmful microbes in wine and milk, and the process was named after him."],
["Steel plough", "John Deere", 1837, "Food", "Deere's polished steel plough cut through prairie soil that had stopped iron ploughs."],
["Mechanical reaper", "Cyrus McCormick", 1831, "Food", "McCormick built his first reaper in 1831 and patented it in 1834. It cut grain far faster than hand harvesting."],
["Ammonia synthesis (Haber-Bosch)", "Fritz Haber and Carl Bosch", 1909, "Food", "Haber showed in 1909 how to make ammonia from nitrogen and hydrogen. Bosch scaled it up to make fertiliser possible on a huge scale."],
["Bread-slicing machine", "Otto Rohwedder", 1928, "Food", "Rohwedder's machine sliced and wrapped loaves of bread. The first sliced bread went on sale in the United States in 1928."],
["Breakfast cereal flakes", "John Harvey Kellogg and Will Keith Kellogg", 1894, "Food", "While working at a health sanatorium, the Kellogg brothers accidentally made flaked wheat in 1894."],
["Ferris wheel", "George Ferris", 1893, "Entertainment", "Ferris built a giant wheel for the 1893 Chicago World's Fair. Its cars rose about 80 metres."],
["Roller coaster", "LaMarcus Thompson", 1884, "Entertainment", "Thompson's Switchback Railway at Coney Island in 1884 was one of the first roller coasters."],
["Slot machine", "Charles Fey", 1895, "Entertainment", "Fey's three-reel 'Liberty Bell' machine was built in San Francisco in 1895."],
["Electric guitar", "George Beauchamp and Adolph Rickenbacker", 1931, "Entertainment", "The first commercial electric guitar, nicknamed the Frying Pan, was designed in 1931 with a magnetic pickup."],
["Modular synthesizer", "Robert Moog", 1964, "Entertainment", "Moog's modular synthesizer used voltage control, so musicians could shape sound with knobs and patch cords."],
["Arcade video game (Pong)", "Nolan Bushnell and Allan Alcorn", 1972, "Entertainment", "Atari's Pong was a simple tennis game that became a hit in bars and arcades in 1972."],
["3x3x3 cube puzzle", "Erno Rubik", 1974, "Entertainment", "Rubik designed the cube in Budapest in 1974 as a way to teach about three-dimensional structures."],
["Compact disc", "Philips and Sony", 1982, "Entertainment", "The compact disc, launched in 1982, stored digital audio that was read by a laser."],
["Jigsaw puzzle", "John Spilsbury", 1767, "Entertainment", "Spilsbury mounted maps on wood and cut along the borders to teach geography to children."],
["Analytical Engine (design)", "Charles Babbage", 1837, "Computing", "Babbage designed the Analytical Engine, a general-purpose mechanical computer. It was never fully built in his lifetime."],
["Punched cards for looms", "Joseph Marie Jacquard", 1804, "Computing", "Jacquard's loom used punched cards to control woven patterns. Babbage later borrowed the idea for his engines."],
["ENIAC", "J. Presper Eckert and John Mauchly", 1945, "Computing", "ENIAC, completed in 1945, filled a large room and was used for artillery and nuclear weapons calculations."],
["Transistor", "John Bardeen, Walter Brattain and William Shockley", 1947, "Computing", "The first transistor was demonstrated at Bell Labs in December 1947, replacing bulky vacuum tubes."],
["Integrated circuit", "Jack Kilby", 1958, "Computing", "Kilby built a working integrated circuit at Texas Instruments in 1958, putting several components on one chip."],
["Microprocessor", "Federico Faggin, Marcian Hoff and Stanley Mazor", 1971, "Computing", "The Intel 4004 put a whole central processing unit on one chip, and it ran at about 740 kHz."],
["Computer mouse", "Douglas Engelbart", 1964, "Computing", "Engelbart's team built the first mouse in 1964 and showed it publicly in 1968."],
["Floppy disk", "IBM engineers led by David Noble", 1971, "Computing", "IBM's 8-inch floppy disk stored data on a flexible magnetic disk and was introduced in 1971."],
["Barcode", "Norman Woodland and Bernard Silver", 1952, "Computing", "Woodland and Silver patented the barcode in 1952, inspired by Morse code. The first retail scan was in 1974."],
["World Wide Web", "Tim Berners-Lee", 1989, "Computing", "Berners-Lee proposed the World Wide Web at CERN in 1989, and built the first web server and browser in 1990."],
["Hard disk drive", "IBM team behind the RAMAC 305", 1956, "Computing", "IBM's RAMAC 305 was the first commercial hard disk drive. It stored about 5 megabytes on 50 large disks."]
];

// t: "All"  // t: "Home"  // t: "Transport"  // t: "Communication"  // t: "Health"  // t: "Science"  // t: "Food"  // t: "Entertainment"  // t: "Computing"
var CATS = ["All", "Home", "Transport", "Communication", "Health", "Science", "Food", "Entertainment", "Computing"];

function build() {
    return ROWS.map(function (r) { return { n: r[0], who: r[1], y: r[2], cat: r[3], story: r[4] }; });
}

function group(n) { return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ","); }

// Quiz: kind 0 "who invented", kind 1 "in what year". Options are distinct.
function makeQuiz(list, n, rnd) {
    var out = [], guard = 0, used = {};
    var shuffle = function (a) { for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t; } return a; };
    while (out.length < n && guard++ < 5000) {
        var kind = out.length % 2, d = list[Math.floor(rnd() * list.length)], q, correct, opts;
        if (used[d.n] && guard < 4000) continue;
        if (kind === 0) {
            q = "Who invented or developed the " + d.n + "?";
            correct = d.who;
            var seen = {}; seen[correct] = 1; opts = [correct];
            var t = 0;
            while (opts.length < 4 && t++ < 2000) {
                var o = list[Math.floor(rnd() * list.length)].who;
                if (!seen[o]) { seen[o] = 1; opts.push(o); }
            }
        } else {
            q = "In what year was the " + d.n + " invented?";
            correct = String(d.y);
            var seenY = {}; seenY[correct] = 1; opts = [correct];
            var t2 = 0;
            while (opts.length < 4 && t2++ < 2000) {
                var yy = String(d.y + Math.round((rnd() - 0.5) * 60) || d.y + 1);
                if (!seenY[yy] && Number(yy) > 0) { seenY[yy] = 1; opts.push(yy); }
            }
        }
        if (opts.length !== 4) continue;
        shuffle(opts);
        used[d.n] = 1;
        out.push({ q: q, opts: opts, ans: opts.indexOf(correct) });
    }
    return out;
}
