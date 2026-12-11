.pragma library
// name|capital|continent|population (millions, approx.)|area km2|languages|currency|calling code
var ROWS = [
"Afghanistan|Kabul|Asia|42.2|652230|Pashto, Dari|Afghan afghani|+93",
"Albania|Tirana|Europe|2.4|28748|Albanian|Albanian lek|+355",
"Algeria|Algiers|Africa|46.2|2381741|Arabic, Tamazight|Algerian dinar|+213",
"Andorra|Andorra la Vella|Europe|0.08|468|Catalan|Euro|+376",
"Angola|Luanda|Africa|36.7|1246700|Portuguese|Angolan kwanza|+244",
"Antigua and Barbuda|St. John's|North America|0.1|442|English|East Caribbean dollar|+1-268",
"Argentina|Buenos Aires|South America|46.2|2780400|Spanish|Argentine peso|+54",
"Armenia|Yerevan|Asia|2.8|29743|Armenian|Armenian dram|+374",
"Australia|Canberra|Oceania|26.6|7692024|English|Australian dollar|+61",
"Austria|Vienna|Europe|9.1|83871|German|Euro|+43",
"Azerbaijan|Baku|Asia|10.2|86600|Azerbaijani|Azerbaijani manat|+994",
"Bahamas|Nassau|North America|0.4|13943|English|Bahamian dollar|+1-242",
"Bahrain|Manama|Asia|1.6|765|Arabic|Bahraini dinar|+973",
"Bangladesh|Dhaka|Asia|173.6|147570|Bengali|Bangladeshi taka|+880",
"Barbados|Bridgetown|North America|0.28|430|English|Barbadian dollar|+1-246",
"Belarus|Minsk|Europe|9.2|207600|Belarusian, Russian|Belarusian ruble|+375",
"Belgium|Brussels|Europe|11.8|30528|Dutch, French, German|Euro|+32",
"Belize|Belmopan|North America|0.4|22966|English|Belize dollar|+501",
"Benin|Porto-Novo|Africa|14.4|114763|French|CFA franc (XOF)|+229",
"Bhutan|Thimphu|Asia|0.8|38394|Dzongkha|Bhutanese ngultrum|+975",
"Bolivia|Sucre|South America|12.3|1098581|Spanish, Quechua, Aymara|Boliviano|+591",
"Bosnia and Herzegovina|Sarajevo|Europe|3.2|51209|Bosnian, Croatian, Serbian|Convertible mark|+387",
"Botswana|Gaborone|Africa|2.6|581730|English, Setswana|Botswana pula|+267",
"Brazil|Brasilia|South America|212.6|8515767|Portuguese|Brazilian real|+55",
"Brunei|Bandar Seri Begawan|Asia|0.5|5765|Malay, English|Brunei dollar|+673",
"Bulgaria|Sofia|Europe|6.4|110879|Bulgarian|Bulgarian lev|+359",
"Burkina Faso|Ouagadougou|Africa|23.3|272967|French|CFA franc (XOF)|+226",
"Burundi|Gitega|Africa|13.2|27834|Kirundi, French|Burundian franc|+257",
"Cabo Verde|Praia|Africa|0.6|4033|Portuguese|Cape Verdean escudo|+238",
"Cambodia|Phnom Penh|Asia|17.7|181035|Khmer|Riel|+855",
"Cameroon|Yaounde|Africa|28.6|475442|French, English|CFA franc (XAF)|+237",
"Canada|Ottawa|North America|41.3|9984670|English, French|Canadian dollar|+1",
"Central African Republic|Bangui|Africa|5.6|622984|French, Sango|CFA franc (XAF)|+236",
"Chad|N'Djamena|Africa|18.3|1284000|French, Arabic|CFA franc (XAF)|+235",
"Chile|Santiago|South America|19.6|756102|Spanish|Chilean peso|+56",
"China|Beijing|Asia|1410|9596961|Mandarin Chinese|Renminbi (yuan)|+86",
"Colombia|Bogota|South America|52.1|1141748|Spanish|Colombian peso|+57",
"Comoros|Moroni|Africa|0.9|2235|Comorian, Arabic, French|Comorian franc|+269",
"Congo (Republic)|Brazzaville|Africa|6.1|342000|French, Lingala|CFA franc (XAF)|+242",
"Congo (DR)|Kinshasa|Africa|102.3|2344858|French, Lingala, Swahili|Congolese franc|+243",
"Costa Rica|San Jose|North America|5.2|51100|Spanish|Costa Rican colon|+506",
"Cote d'Ivoire|Yamoussoukro|Africa|29.4|322463|French|CFA franc (XOF)|+225",
"Croatia|Zagreb|Europe|3.9|56594|Croatian|Euro|+385",
"Cuba|Havana|North America|11|109884|Spanish|Cuban peso|+53",
"Cyprus|Nicosia|Europe|1.4|9251|Greek, Turkish|Euro|+357",
"Czechia|Prague|Europe|10.9|78871|Czech|Czech koruna|+420",
"Denmark|Copenhagen|Europe|6|43094|Danish|Danish krone|+45",
"Djibouti|Djibouti|Africa|1.1|23200|French, Arabic|Djiboutian franc|+253",
"Dominica|Roseau|North America|0.07|751|English|East Caribbean dollar|+1-767",
"Dominican Republic|Santo Domingo|North America|11.4|48671|Spanish|Dominican peso|+1-809",
"Ecuador|Quito|South America|18.2|283561|Spanish, Quechua|US dollar|+593",
"Egypt|Cairo|Africa|112.7|1002450|Arabic|Egyptian pound|+20",
"El Salvador|San Salvador|North America|6.3|21041|Spanish|US dollar|+503",
"Equatorial Guinea|Malabo|Africa|1.7|28051|Spanish, French, Portuguese|CFA franc (XAF)|+240",
"Eritrea|Asmara|Africa|3.7|117600|Tigrinya, Arabic, English|Eritrean nakfa|+291",
"Estonia|Tallinn|Europe|1.4|45227|Estonian|Euro|+372",
"Eswatini|Mbabane|Africa|1.2|17364|English, Swazi|Lilangeni|+268",
"Ethiopia|Addis Ababa|Africa|129.7|1104300|Amharic|Ethiopian birr|+251",
"Fiji|Suva|Oceania|0.93|18272|English, Fijian, Hindustani|Fijian dollar|+679",
"Finland|Helsinki|Europe|5.6|338455|Finnish, Swedish|Euro|+358",
"France|Paris|Europe|68.2|643801|French|Euro|+33",
"Gabon|Libreville|Africa|2.4|267668|French|CFA franc (XAF)|+241",
"Gambia|Banjul|Africa|2.8|11295|English|Dalasi|+220",
"Georgia|Tbilisi|Asia|3.7|69700|Georgian|Georgian lari|+995",
"Germany|Berlin|Europe|84.5|357592|German|Euro|+49",
"Ghana|Accra|Africa|34.1|238533|English|Ghanaian cedi|+233",
"Greece|Athens|Europe|10.4|131957|Greek|Euro|+30",
"Grenada|St. George's|North America|0.13|344|English|East Caribbean dollar|+1-473",
"Guatemala|Guatemala City|North America|18.1|108889|Spanish, Mayan languages|Quetzal|+502",
"Guinea|Conakry|Africa|14.2|245857|French|Guinean franc|+224",
"Guinea-Bissau|Bissau|Africa|2.2|36125|Portuguese|CFA franc (XOF)|+245",
"Guyana|Georgetown|South America|0.8|214969|English|Guyanese dollar|+592",
"Haiti|Port-au-Prince|North America|11.7|27750|French, Haitian Creole|Gourde|+509",
"Honduras|Tegucigalpa|North America|10.6|112492|Spanish|Lempira|+504",
"Hungary|Budapest|Europe|9.6|93028|Hungarian|Forint|+36",
"Iceland|Reykjavik|Europe|0.4|103000|Icelandic|Icelandic krona|+354",
"India|New Delhi|Asia|1450|3287263|Hindi, English|Indian rupee|+91",
"Indonesia|Jakarta|Asia|281.2|1904569|Indonesian|Rupiah|+62",
"Iran|Tehran|Asia|90.4|1648195|Persian|Iranian rial|+98",
"Iraq|Baghdad|Asia|46.5|438317|Arabic, Kurdish|Iraqi dinar|+964",
"Ireland|Dublin|Europe|5.3|70273|English, Irish|Euro|+353",
"Israel|Jerusalem|Asia|9.9|22072|Hebrew, Arabic|New Israeli shekel|+972",
"Italy|Rome|Europe|58.9|301340|Italian|Euro|+39",
"Jamaica|Kingston|North America|2.8|10991|English|Jamaican dollar|+1-876",
"Japan|Tokyo|Asia|123.8|377975|Japanese|Japanese yen|+81",
"Jordan|Amman|Asia|11.5|89342|Arabic|Jordanian dinar|+962",
"Kazakhstan|Astana|Asia|20.3|2724900|Kazakh, Russian|Kazakhstani tenge|+7",
"Kenya|Nairobi|Africa|55.1|580367|Swahili, English|Kenyan shilling|+254",
"Kiribati|South Tarawa|Oceania|0.12|811|English, Gilbertese|Australian dollar|+686",
"Kuwait|Kuwait City|Asia|4.9|17818|Arabic|Kuwaiti dinar|+965",
"Kyrgyzstan|Bishkek|Asia|7|199951|Kyrgyz, Russian|Kyrgyzstani som|+996",
"Laos|Vientiane|Asia|7.7|236800|Lao|Lao kip|+856",
"Latvia|Riga|Europe|1.9|64589|Latvian|Euro|+371",
"Lebanon|Beirut|Asia|5.5|10452|Arabic|Lebanese pound|+961",
"Lesotho|Maseru|Africa|2.3|30355|Sesotho, English|Loti|+266",
"Liberia|Monrovia|Africa|5.4|111369|English|Liberian dollar|+231",
"Libya|Tripoli|Africa|7.5|1759540|Arabic|Libyan dinar|+218",
"Liechtenstein|Vaduz|Europe|0.04|160|German|Swiss franc|+423",
"Lithuania|Vilnius|Europe|2.9|65300|Lithuanian|Euro|+370",
"Luxembourg|Luxembourg|Europe|0.67|2586|Luxembourgish, French, German|Euro|+352",
"Madagascar|Antananarivo|Africa|31.6|587041|Malagasy, French|Malagasy ariary|+261",
"Malawi|Lilongwe|Africa|21.5|118484|English, Chichewa|Malawian kwacha|+265",
"Malaysia|Kuala Lumpur|Asia|34.3|330803|Malay|Malaysian ringgit|+60",
"Maldives|Male|Asia|0.5|298|Dhivehi|Maldivian rufiyaa|+960",
"Mali|Bamako|Africa|23.8|1240192|French|CFA franc (XOF)|+223",
"Malta|Valletta|Europe|0.55|316|Maltese, English|Euro|+356",
"Marshall Islands|Majuro|Oceania|0.04|181|Marshallese, English|US dollar|+692",
"Mauritania|Nouakchott|Africa|4.9|1030700|Arabic|Mauritanian ouguiya|+222",
"Mauritius|Port Louis|Africa|1.3|2040|English, French|Mauritian rupee|+230",
"Mexico|Mexico City|North America|129.7|1964375|Spanish|Mexican peso|+52",
"Micronesia|Palikir|Oceania|0.1|702|English|US dollar|+691",
"Moldova|Chisinau|Europe|2.4|33846|Romanian|Moldovan leu|+373",
"Monaco|Monaco|Europe|0.04|2.1|French|Euro|+377",
"Mongolia|Ulaanbaatar|Asia|3.5|1564116|Mongolian|Mongolian togrog|+976",
"Montenegro|Podgorica|Europe|0.6|13812|Montenegrin|Euro|+382",
"Morocco|Rabat|Africa|37.8|446550|Arabic, Berber|Moroccan dirham|+212",
"Mozambique|Maputo|Africa|34.7|801590|Portuguese|Mozambican metical|+258",
"Myanmar|Naypyidaw|Asia|54.6|676578|Burmese|Kyat|+95",
"Namibia|Windhoek|Africa|2.6|824292|English, Afrikaans|Namibian dollar|+264",
"Nauru|Yaren|Oceania|0.013|21|Nauruan, English|Australian dollar|+674",
"Nepal|Kathmandu|Asia|30.9|147181|Nepali|Nepalese rupee|+977",
"Netherlands|Amsterdam|Europe|17.9|41850|Dutch|Euro|+31",
"New Zealand|Wellington|Oceania|5.3|268021|English, Maori|New Zealand dollar|+64",
"Nicaragua|Managua|North America|7|130373|Spanish|Cordoba|+505",
"Niger|Niamey|Africa|27.2|1267000|French|CFA franc (XOF)|+227",
"Nigeria|Abuja|Africa|223.8|923768|English|Nigerian naira|+234",
"North Korea|Pyongyang|Asia|26.1|120538|Korean|North Korean won|+850",
"North Macedonia|Skopje|Europe|1.8|25713|Macedonian, Albanian|Macedonian denar|+389",
"Norway|Oslo|Europe|5.5|385207|Norwegian|Norwegian krone|+47",
"Oman|Muscat|Asia|4.7|309500|Arabic|Omani rial|+968",
"Pakistan|Islamabad|Asia|240.5|881913|Urdu, English|Pakistani rupee|+92",
"Palau|Ngerulmud|Oceania|0.02|459|Palauan, English|US dollar|+680",
"Palestine|Ramallah|Asia|5.5|6020|Arabic|Israeli shekel, Jordanian dinar|+970",
"Panama|Panama City|North America|4.5|75417|Spanish|Balboa (US dollar used)|+507",
"Papua New Guinea|Port Moresby|Oceania|10.3|462840|English, Tok Pisin, Hiri Motu|Kina|+675",
"Paraguay|Asuncion|South America|6.8|406752|Spanish, Guarani|Guarani|+595",
"Peru|Lima|South America|34|1285216|Spanish, Quechua|Sol|+51",
"Philippines|Manila|Asia|115.8|300000|Filipino, English|Philippine peso|+63",
"Poland|Warsaw|Europe|36.7|312696|Polish|Polish zloty|+48",
"Portugal|Lisbon|Europe|10.6|92212|Portuguese|Euro|+351",
"Qatar|Doha|Asia|2.7|11586|Arabic|Qatari riyal|+974",
"Romania|Bucharest|Europe|19|238397|Romanian|Romanian leu|+40",
"Russia|Moscow|Europe|144.4|17098242|Russian|Russian ruble|+7",
"Rwanda|Kigali|Africa|14.1|26338|Kinyarwanda, French, English|Rwandan franc|+250",
"Saint Kitts and Nevis|Basseterre|North America|0.05|261|English|East Caribbean dollar|+1-869",
"Saint Lucia|Castries|North America|0.18|616|English|East Caribbean dollar|+1-758",
"Saint Vincent and the Grenadines|Kingstown|North America|0.11|389|English|East Caribbean dollar|+1-784",
"Samoa|Apia|Oceania|0.22|2842|Samoan, English|Tala|+685",
"San Marino|San Marino|Europe|0.034|61|Italian|Euro|+378",
"Sao Tome and Principe|Sao Tome|Africa|0.23|964|Portuguese|Sao Tome dobra|+239",
"Saudi Arabia|Riyadh|Asia|36.9|2149690|Arabic|Saudi riyal|+966",
"Senegal|Dakar|Africa|18.1|196722|French, Wolof|CFA franc (XOF)|+221",
"Serbia|Belgrade|Europe|6.6|88361|Serbian|Serbian dinar|+381",
"Seychelles|Victoria|Africa|0.1|459|Seychellois Creole, English, French|Seychellois rupee|+248",
"Sierra Leone|Freetown|Africa|8.8|71740|English|Leone|+232",
"Singapore|Singapore|Asia|6.1|728|English, Malay, Mandarin, Tamil|Singapore dollar|+65",
"Slovakia|Bratislava|Europe|5.4|49035|Slovak|Euro|+421",
"Slovenia|Ljubljana|Europe|2.1|20273|Slovene|Euro|+386",
"Solomon Islands|Honiara|Oceania|0.8|28896|English|Solomon Islands dollar|+677",
"Somalia|Mogadishu|Africa|18.5|637657|Somali, Arabic|Somali shilling|+252",
"South Africa|Pretoria|Africa|63.6|1221037|Eleven official languages incl. Zulu, Xhosa, Afrikaans, English|South African rand|+27",
"South Korea|Seoul|Asia|51.7|100210|Korean|South Korean won|+82",
"South Sudan|Juba|Africa|11.4|619745|English|South Sudanese pound|+211",
"Spain|Madrid|Europe|48.6|505990|Spanish, Catalan, Basque, Galician|Euro|+34",
"Sri Lanka|Sri Jayawardenepura Kotte|Asia|22.2|65610|Sinhala, Tamil|Sri Lankan rupee|+94",
"Sudan|Khartoum|Africa|50.6|1861484|Arabic, English|Sudanese pound|+249",
"Suriname|Paramaribo|South America|0.6|163820|Dutch|Surinamese dollar|+597",
"Sweden|Stockholm|Europe|10.6|450295|Swedish|Swedish krona|+46",
"Switzerland|Bern|Europe|9|41285|German, French, Italian, Romansh|Swiss franc|+41",
"Syria|Damascus|Asia|23|185180|Arabic|Syrian pound|+963",
"Tajikistan|Dushanbe|Asia|10|143100|Tajik, Russian|Tajikistani somoni|+992",
"Tanzania|Dodoma|Africa|67.4|947303|Swahili, English|Tanzanian shilling|+255",
"Thailand|Bangkok|Asia|71.7|513120|Thai|Thai baht|+66",
"Timor-Leste|Dili|Asia|1.4|14874|Tetum, Portuguese|US dollar|+670",
"Togo|Lome|Africa|9.4|56785|French|CFA franc (XOF)|+228",
"Tonga|Nuku'alofa|Oceania|0.1|747|Tongan, English|Pa'anga|+676",
"Trinidad and Tobago|Port of Spain|North America|1.5|5130|English|Trinidad and Tobago dollar|+1-868",
"Tunisia|Tunis|Africa|12.5|163610|Arabic|Tunisian dinar|+216",
"Turkey|Ankara|Asia|85.3|783562|Turkish|Turkish lira|+90",
"Turkmenistan|Ashgabat|Asia|6.7|488100|Turkmen|Turkmenistani manat|+993",
"Tuvalu|Funafuti|Oceania|0.011|26|Tuvaluan, English|Australian dollar|+688",
"Uganda|Kampala|Africa|48.6|241550|English, Swahili|Ugandan shilling|+256",
"Ukraine|Kyiv|Europe|36.7|603550|Ukrainian|Ukrainian hryvnia|+380",
"United Arab Emirates|Abu Dhabi|Asia|10|83600|Arabic|UAE dirham|+971",
"United Kingdom|London|Europe|69.3|243610|English, Welsh, Scottish Gaelic|Pound sterling|+44",
"United States|Washington, D.C.|North America|340.1|9833520|English|US dollar|+1",
"Uruguay|Montevideo|South America|3.4|176215|Spanish|Uruguayan peso|+598",
"Uzbekistan|Tashkent|Asia|36|448978|Uzbek, Russian|Uzbekistani som|+998",
"Vanuatu|Port Vila|Oceania|0.32|12189|Bislama, English, French|Vanuatu vatu|+678",
"Vatican City|Vatican City|Europe|0.0008|0.44|Italian, Latin|Euro|+39",
"Venezuela|Caracas|South America|28.4|916445|Spanish|Venezuelan bolivar|+58",
"Vietnam|Hanoi|Asia|101.3|331212|Vietnamese|Vietnamese dong|+84",
"Yemen|Sanaa|Asia|34.4|527968|Arabic|Yemeni rial|+967",
"Zambia|Lusaka|Africa|20.6|752612|English, Bemba, Nyanja|Zambian kwacha|+260",
"Zimbabwe|Harare|Africa|16.3|390757|English, Shona, Ndebele|Zimbabwean ZiG (US dollar also used)|+263"
];

// Parse the rows into objects.
function parse() {
    var out = [];
    for (var i = 0; i < ROWS.length; i++) {
        var f = ROWS[i].split("|");
        out.push({ name: f[0], cap: f[1], cont: f[2], popM: parseFloat(f[3]), area: parseInt(f[4], 10),
                   lang: f[5], cur: f[6], code: f[7] });
    }
    return out;
}

var CONTINENTS = ["Africa", "Asia", "Europe", "North America", "South America", "Oceania"];
// t: "Africa"  // t: "Asia"  // t: "Europe"  // t: "North America"  // t: "South America"  // t: "Oceania"

function group(n) { return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ","); }

// t: "%1 people"  // t: "%1 billion"  // t: "%1 million"
function popText(m) {
    if (m < 1) return group(Math.round(m * 1000000)) + " people";
    if (m >= 1000) return (m / 1000).toFixed(2) + " billion";
    if (m >= 10) return Math.round(m) + " million";
    return m.toFixed(1) + " million";
}

function areaText(a) { return group(a) + " km²"; }

// Quiz: question kinds 0 capital of X, 1 country of capital Y, 2 calling code of X, 3 continent of X.
// rnd: function returning [0,1). Returns array of {q, opts, ans} where ans is the index in opts.
function makeQuiz(list, n, rnd) {
    var codeCount = {};
    list.forEach(function (c) { codeCount[c.code] = (codeCount[c.code] || 0) + 1; });
    var pool = list.slice();
    var out = [];
    var guard = 0;
    while (out.length < n && guard++ < 5000) {
        var kind = out.length % 4;
        var c = pool[Math.floor(rnd() * pool.length)];
        var q, correct, field, distract = [];
        if (kind === 0) {
            q = "What is the capital of " + c.name + "?"; correct = c.cap;   // t: "What is the capital of %1?"
            field = "cap";
        } else if (kind === 1) {
            q = "Which country has the capital " + c.cap + "?"; correct = c.name;   // t: "Which country has the capital %1?"
            field = "name";
        } else if (kind === 2) {
            if (codeCount[c.code] > 1) continue;
            q = "Which country uses the calling code " + c.code + "?"; correct = c.name;   // t: "Which country uses the calling code %1?"
            field = "name";
        } else {
            q = "Which continent is " + c.name + " in?"; correct = c.cont;   // t: "Which continent is %1 in?"
            field = "cont";
        }
        var pickFrom = field === "cont" ? CONTINENTS : list.map(function (x) { return x[field]; });
        var seen = {}; seen[correct] = true;
        var tries = 0;
        while (distract.length < 3 && tries++ < 2000) {
            var v;
            if (field === "cont") v = pickFrom[Math.floor(rnd() * pickFrom.length)];
            else v = list[Math.floor(rnd() * list.length)][field];
            if (!seen[v]) {
                // for calling-code questions the distractor is a country name; ensure it is not the same country
                seen[v] = true; distract.push(v);
            }
        }
        if (distract.length < 3) continue;
        var opts = [correct].concat(distract);
        // shuffle
        for (var i = opts.length - 1; i > 0; i--) {
            var j = Math.floor(rnd() * (i + 1)); var t = opts[i]; opts[i] = opts[j]; opts[j] = t;
        }
        out.push({ q: q, opts: opts, ans: opts.indexOf(correct) });
        pool.splice(pool.indexOf(c), 1);
        if (pool.length === 0) pool = list.slice();
    }
    return out;
}
