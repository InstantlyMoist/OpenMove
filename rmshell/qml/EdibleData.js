.pragma library
// Common wild edibles of temperate Europe. Identification is never fully possible from a description alone:
// use this as a starting point, learn with an expert, and never eat anything you are not certain of.
var PLANTS = [
  { name: "Dandelion", latin: "Taraxacum officinale", season: "Spring to autumn (leaves); flowers in spring",
    id: "Leaves in a rosette, with deep, jagged, triangular lobes that point backwards toward the base. Hairless. The leafless flower stalks are hollow and exude milky sap when broken, each carrying one yellow flower head.",
    lookalike: "Cat’s-ear (Hypochaeris radicata): hairy leaves, branched flower stalks with several flowers, solid stems. Also edible, but less pleasant. Smooth sow-thistles are edible too.",
    use: "Young leaves in salads (bitter; blanch if too strong). Flowers for fritters or wine. Roasted roots make a coffee-like drink.",
    caution: "Avoid if you are allergic to the daisy family. Do not pick from roadsides or treated lawns." },

  { name: "Wild garlic", latin: "Allium ursinum (ramsons)", season: "Spring, leaves from late winter; white flowers in April and May",
    id: "Broad, lance-shaped, glossy leaves, each on its own stalk arising from the ground. Crushed leaves smell strongly of garlic. Starry white flower clusters on a triangular stem. Grows in damp, shady woodland.",
    lookalike: "LETHAL: Lily of the valley (Convallaria majalis) and Autumn crocus (Colchicum autumnale) both grow in similar places and have similar leaves, but they have NO garlic smell. Lords-and-ladies (Arum maculatum) is also toxic. Smell the crushed leaf every time.",
    use: "Leaves in soups, pesto, omelettes and butter. Flowers in salads. Eat cooked or raw in small amounts.",
    caution: "Do not gather without the garlic smell test. If in doubt, leave it." },

  { name: "Stinging nettle", latin: "Urtica dioica", season: "Spring to autumn; tips are best in spring",
    id: "Opposite, heart-shaped, serrated leaves with fine stinging hairs on the stem and undersides. Greenish flower clusters hang in leaf joints. Grows in rich soil, often near walls, rivers and farms.",
    lookalike: "Dead-nettles (Lamium species) have square stems, lip-shaped flowers and do not sting. They are also edible. Dead-nettle is the mild look-alike; there is no toxic lookalike among common nettles.",
    use: "Young tops in soup, tea, pesto or cooked like spinach. Dried leaves make a mild tea. Very rich in vitamins and iron.",
    caution: "The sting is destroyed by cooking or drying. Always wear gloves or grab firmly when picking. Do not eat raw." },

  { name: "Elder", latin: "Sambucus nigra", season: "Flowers early summer; berries late summer and autumn",
    id: "Compound leaves with five to seven toothed leaflets. Large flat clusters of cream flowers with a sweet scent. Dark purple-black berries hang in drooping clusters. Common in hedges and on waste ground.",
    lookalike: "Dwarf elder (Sambucus ebulus) is a herbaceous plant with an unpleasant smell and toxic berries. Red-berried elder (Sambucus racemosa) is not recommended to eat.",
    use: "Flowers for cordial, fritters or tea. Berries must be cooked before eating, for example in jelly, syrup or pies.",
    caution: "Never eat the leaves, stems, bark or roots, or raw berries. Do not eat the berries unless cooked and ripe." },

  { name: "Blackberry", latin: "Rubus fruticosus (bramble)", season: "Late summer to autumn for fruit",
    id: "Arching, thorny canes. Leaves divided into three to five toothed leaflets. Berries are red, then black when ripe, made of many small beads clustered together. Common in hedgerows, woodland edges and scrub.",
    lookalike: "Raspberries and dewberries are closely related and also edible. Few toxic look-alikes exist. The main risk is contamination from roadsides, dog walkers and sprayed fields.",
    use: "Eat fresh, or make jam, crumble or syrup. Ripe berries fall off the stem easily; unripe ones are hard and sour.",
    caution: "Pick away from roads and sprayed fields. Wash the fruit, and check for maggots or mould." },

  { name: "Wild strawberry", latin: "Fragaria vesca", season: "Late spring to summer",
    id: "Three toothed leaflets on each leaf stalk, with the terminal leaflet on a longer stalk. Five-petalled white flowers. Small red fruit with the seeds on the outside. Runners spread over the ground from the base of the plant.",
    lookalike: "Barren strawberry (Potentilla sterilis) has similar leaves and yellow flowers and produces dry, tasteless fruit. It is not dangerous but is worth avoiding for food.",
    use: "Eat fresh, or make jam or fruit syrup. Leaves can be dried for a tea.",
    caution: "Pick in clean places away from roads and dogs. Fruit can carry parasites; wash it." },

  { name: "Rosehip", latin: "Rosa canina (dog rose)", season: "Autumn into winter, after the first frosts",
    id: "Arching rose bush with hooked prickles and pinnate leaves with five to seven oval leaflets. Pink flowers in summer. Bright orange-red fruit (hips) with a crown of sepals at the top.",
    lookalike: "Few dangerous look-alikes among the roses. Other red fruits on shrubs may be toxic, so only pick hips on a clearly identified rose bush.",
    use: "Hips for syrup, jelly, tea or soup. Very high in vitamin C.",
    caution: "The seeds and fine hairs inside the hips are irritating. Split the hips, scrape out the hairs and seeds, and strain the pulp through cloth." },

  { name: "Common sorrel", latin: "Rumex acetosa", season: "Spring to summer; leaves best before flowering",
    id: "Arrow-shaped leaves with two backward-pointing lobes at the base. Sour, lemony taste. Clusters of small reddish-green flowers on tall stems. Grows in grassland and meadows.",
    lookalike: "Lords-and-ladies (Arum maculatum) has glossy, arrow-shaped leaves and is toxic; it has no sourness and does not grow in meadows in the same way. Broad-leaved dock is bitter but not toxic.",
    use: "Young leaves in salads, soups and sauces, especially with fish. Use in small amounts.",
    caution: "Sorrel contains oxalic acid. Avoid large amounts, and avoid it if you have kidney problems or gout." },

  { name: "Wild carrot", latin: "Daucus carota (Queen Anne’s lace)", season: "Summer to autumn",
    id: "Hairy, ridged stem. Finely divided, feathery leaves. Flat-topped white umbel of flowers, with a ring of green bracts beneath it that curls inward as the seeds mature. Smells of carrot when crushed.",
    lookalike: "EXTREMELY DANGEROUS: Hemlock (Conium maculatum) has a smooth stem with purple blotches, no hairs, a mousy or musty smell and no bract ring. Hemlock water-dropwort (Oenanthe crocata) is even more toxic. Many umbellifer plants are dangerous; do not eat any umbellifer unless you are certain.",
    use: "Roots are edible but tough; cook them. Young leaves and seeds are used as flavouring.",
    caution: "Learn hemlock first, and do not touch or eat any umbellifer without certain identification." }
];

// Plants to avoid or never touch, shown on the warnings page.
var DANGER = [
  "Lily of the valley: leaves look like wild garlic, but it is highly toxic.",
  "Autumn crocus: leaves look like wild garlic in spring; flowers appear in autumn. Very toxic.",
  "Hemlock and hemlock water-dropwort: umbellifers with deadly toxins. Never eat any umbellifer you have not identified.",
  "Yew: the seeds and needles are toxic. The red fleshy cup around the seed is edible but the seed is not.",
  "Foxglove, deadly nightshade and laburnum seeds: all highly toxic.",
  "Giant hogweed: its sap makes skin extremely sensitive to sunlight and causes severe burns. Do not touch.",
  "Death cap and other mushrooms: many deadly species. Do not eat wild mushrooms without expert identification."
];
