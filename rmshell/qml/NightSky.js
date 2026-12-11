.pragma library
// Night Sky maths: stars (J2000), Sun, Moon and planets (Schlyter low-precision elements)

var STARS = "Sirius|6.752|-16.716|-1.46;Canopus|6.399|-52.696|-0.74;Arcturus|14.261|19.182|-0.05;Rigil Kentaurus|14.660|-60.834|-0.01;Vega|18.616|38.784|0.03;Capella|5.278|45.998|0.08;Rigel|5.242|-8.202|0.13;Procyon|7.655|5.225|0.34;Achernar|1.629|-57.237|0.46;Betelgeuse|5.919|7.407|0.50;Hadar|14.064|-60.373|0.61;Altair|19.846|8.868|0.76;Acrux|12.443|-63.099|0.76;Aldebaran|4.599|16.509|0.85;Antares|16.490|-26.432|0.96;Spica|13.420|-11.161|0.97;Pollux|7.755|28.026|1.14;Fomalhaut|22.961|-29.622|1.16;Deneb|20.690|45.280|1.25;Mimosa|12.795|-59.689|1.25;Regulus|10.140|11.967|1.35;Adhara|6.977|-28.972|1.50;Castor|7.577|31.888|1.58;Gacrux|12.519|-57.113|1.64;Shaula|17.560|-37.104|1.62;Bellatrix|5.419|6.350|1.64;Elnath|5.438|28.608|1.65;Miaplacidus|9.220|-69.717|1.67;Alnilam|5.604|-1.202|1.69;Alnitak|5.679|-1.943|1.74;Alioth|12.900|55.960|1.77;Dubhe|11.062|61.751|1.79;Mirfak|3.405|49.861|1.79;Wezen|7.140|-26.393|1.84;Sargas|17.622|-42.998|1.86;Kaus Australis|18.403|-34.385|1.85;Avior|8.375|-59.509|1.86;Alkaid|13.792|49.313|1.86;Menkalinan|5.992|44.947|1.90;Atria|16.811|-69.028|1.92;Alhena|6.629|16.399|1.93;Peacock|20.427|-56.735|1.94;Regor|8.159|-47.345|1.78;Mirzam|6.378|-17.956|1.98;Alphard|9.460|-8.659|1.98;Polaris|2.530|89.264|1.98;Hamal|2.120|23.462|2.00;Algieba|10.333|19.842|2.01;Diphda|0.726|-17.987|2.04;Mizar|13.399|54.925|2.04;Nunki|18.921|-26.297|2.05;Menkent|14.111|-36.370|2.06;Mirach|1.162|35.621|2.05;Alpheratz|0.139|29.091|2.06;Rasalhague|17.582|12.560|2.07;Kochab|14.845|74.156|2.08;Saiph|5.796|-9.670|2.06;Denebola|11.818|14.572|2.14;Algol|3.136|40.956|2.12;Alnair|22.137|-46.961|1.74;Tiaki|22.711|-46.885|2.1;Muhlifain|12.692|-48.960|2.17;Aspidiske|9.285|-59.275|2.25;Suhail|9.133|-43.433|2.21;Alphecca|15.578|26.715|2.23;Mintaka|5.533|-0.299|2.23;Sadr|20.370|40.257|2.23;Eltanin|17.943|51.489|2.23;Schedar|0.675|56.537|2.23;Naos|8.060|-40.003|2.25;Almach|2.065|42.330|2.26;Caph|0.153|59.150|2.27;Izar|14.750|27.074|2.70;Dschubba|16.006|-22.622|2.30;Larawag|16.836|-34.293|2.30;Merak|11.031|56.382|2.37;Ankaa|0.438|-42.306|2.40;Girtab|17.708|-39.030|2.40;Enif|21.736|9.875|2.39;Scheat|23.063|28.083|2.42;Sabik|17.173|-15.725|2.43;Phecda|11.897|53.695|2.44;Aludra|7.402|-29.303|2.45;Markab|23.079|15.205|2.49;Navi|0.945|60.717|2.47;Aljanah|20.770|33.970|2.46;Acrab|16.091|-19.805|2.62;Alderamin|21.310|62.585|2.45;Ruchbah|1.430|60.235|2.68;Segin|1.907|63.670|3.37;Albireo|19.512|27.960|3.18;Delta Cygni|19.750|45.131|2.87;Thuban|14.073|64.376|3.65;Megrez|12.257|57.033|3.31;Mebsuta|6.732|25.131|3.06;Tejat|6.383|22.514|2.88;Propus|6.248|22.507|3.28;Wasat|7.335|21.982|3.53;Meissa|5.585|9.934|3.39;Cursa|5.131|-5.086|2.79;Zosma|11.235|20.524|2.56;Chertan|11.237|15.430|3.30;Adhafera|10.278|23.417|3.44;Rasalas|9.879|26.007|3.88;Eta Leonis|10.122|16.763|3.50;Seginus|14.535|38.308|3.03;Nekkar|15.032|40.391|3.50;Muphrid|13.911|18.398|2.68;Delta Bootis|15.258|33.315|3.50;Rho Bootis|14.531|30.371|3.60;Nusakan|15.464|29.106|3.68;Theta CrB|15.549|31.359|4.10;Gamma CrB|15.712|26.296|3.80;Delta CrB|15.826|26.068|4.60;Epsilon CrB|15.960|26.878|4.15;Vindemiatrix|13.036|10.959|2.83;Porrima|12.694|-1.449|2.74;Zavijava|11.845|1.765|3.60;Zaniah|12.331|-0.667|3.90;Heze|13.578|-0.596|3.40;Minelauva|12.927|3.397|3.40;Zubenelgenubi|14.848|-16.042|2.75;Zubeneschamali|15.283|-9.383|2.61;Brachium|15.068|-25.282|3.30;Unukalhai|15.738|6.426|2.65;Lesath|17.512|-37.296|2.70;Kaus Media|18.350|-29.828|2.70;Kaus Borealis|18.466|-25.422|2.80;Ascella|19.043|-29.880|2.60;Tau Sagittarii|19.116|-27.670|3.30;Phi Sagittarii|18.761|-26.991|3.20;Alnasl|18.097|-30.424|3.00;Sulafat|18.982|32.690|3.25;Sheliak|18.835|33.363|3.50;Delta Lyrae|18.909|36.899|4.30;Zeta Lyrae|18.746|37.605|4.30;Tarazed|19.771|10.613|2.72;Alshain|19.922|6.407|3.70;Delta Aquilae|19.425|3.115|3.40;Lambda Aquilae|19.104|-4.882|3.40;Theta Aquilae|20.188|-0.821|3.20;Okab|19.090|13.863|3.00;Dabih|20.350|-14.781|3.05;Algedi|20.294|-12.545|3.60;Nashira|21.668|-16.662|3.70;Deneb Algedi|21.784|-16.127|2.85;Psi Capricorni|20.768|-25.271|4.10;Omega Capricorni|20.462|-26.919|4.10;Zeta Capricorni|21.445|-22.411|3.70;Sadalsuud|21.526|-5.571|2.90;Sadalmelik|22.096|-0.320|2.96;Skat|22.911|-15.821|3.30;Ancha|22.280|-7.783|4.20;Sadachbia|22.361|-1.387|3.80;Albali|20.795|-9.496|3.80;Matar|22.717|30.221|2.94;Homam|22.691|10.831|3.40;Algenib|0.220|15.184|2.83;Menkar|3.038|4.090|2.50;Mira|2.322|-2.977|3.00;Acamar|2.971|-40.305|3.20;Zaurak|3.967|-13.509|2.95;Alcyone|3.790|24.105|2.85;Sheratan|1.911|20.808|2.64;Mesarthim|1.892|19.294|3.90;Ras Algethi|17.244|14.390|3.30;Kornephoros|16.504|21.490|2.80;Zeta Herculis|16.688|31.603|2.80;Pi Herculis|17.251|36.809|3.30;Eta Herculis|16.715|38.922|3.50;Sarin|17.251|24.840|3.10;Epsilon Herculis|17.005|30.926|3.90;Cebalrai|17.725|4.567|2.80;Yed Prior|16.239|-3.694|2.74;Yed Post|16.305|-4.693|3.20;Zeta Ophiuchi|16.619|-10.567|2.56;Altarf|8.275|9.186|3.50;Acubens|8.975|11.858|4.30;Asellus Australis|8.745|18.154|3.90;Asellus Borealis|8.721|21.469|4.70;Gienah Corvi|12.263|-17.542|2.59;Kraz|12.573|-23.397|2.65;Algorab|12.498|-16.516|2.95;Minkar|12.169|-22.620|3.00;Imai|12.252|-58.749|2.80;Epsilon Centauri|13.665|-53.466|2.30;Zeta Centauri|13.925|-47.288|2.55;Eta Centauri|14.592|-42.158|2.30;Alpha Lupi|14.699|-47.388|2.30;Beta Lupi|14.976|-43.134|2.70;Alfirk|21.478|70.561|3.20;Errai|23.656|77.632|3.20;Zeta Cephei|22.181|58.201|3.40;Iota Cephei|22.828|66.200|3.50;Rastaban|17.507|52.301|2.80;Grumium|17.892|56.873|3.75;Nu Draconis|17.536|55.173|4.90;Edasich|15.415|58.966|3.30;Eta Draconis|16.400|61.514|2.80;Aldhibah|17.146|65.715|3.20;Altais|19.209|67.662|3.10;Pherkad|15.345|71.834|3.00;Yildun|17.537|86.586|4.35;Epsilon UMi|16.766|82.037|4.20;Zeta UMi|15.734|77.795|4.30;Eta UMi|16.292|75.755|5.00;Zeta Persei|3.902|31.884|2.85;Epsilon Persei|3.964|40.010|2.90;Gamma Persei|3.080|53.506|2.90;Delta Persei|3.715|47.788|3.00;Delta Andromedae|0.655|30.861|3.30;Mu Andromedae|0.946|38.499|3.90;Nu Andromedae|0.830|41.079|4.50;Theta2 Tauri|4.478|15.871|3.40;Gamma Tauri|4.330|15.628|3.65;Delta1 Tauri|4.382|17.543|3.80;Epsilon Tauri|4.477|19.180|3.50;Zeta Tauri|5.627|21.143|3.00;Gomeisa|7.452|8.289|2.90;Omicron2 CMa|7.050|-23.833|3.00;Theta Aurigae|5.995|37.213|2.65;Iota Aurigae|4.950|33.166|2.70;Arneb|5.545|-17.822|2.58;Nihal|5.471|-20.759|2.80;Mu Leporis|5.216|-16.206|3.30;Epsilon Leporis|5.091|-22.371|3.20;Phact|5.661|-34.074|2.65;Wazn|5.850|-35.768|3.10;Markeb|9.368|-55.011|2.50;Theta Carinae|10.716|-64.394|2.76;Beta TrA|15.919|-63.431|2.85;Gamma TrA|15.315|-68.679|3.00;Aldhanab|21.899|-37.365|3.00;Cor Caroli|12.934|38.318|2.90;Chara|12.561|41.357|4.30;Sualocin|20.660|15.912|3.80;Rotanev|20.626|14.595|3.60;Gamma Delphini|20.777|16.124|4.30;Delta Delphini|20.724|15.075|4.40;Gamma Hydrae|13.315|-23.171|3.00;Zeta Hydrae|8.923|5.946|3.10;Epsilon Hydrae|8.779|6.419|3.40;Delta Hydrae|8.628|5.704|4.10;Sigma Hydrae|8.646|3.341|4.40;Eta Hydrae|8.720|3.399|4.30;Nu Hydrae|10.827|-16.194|3.10;Lambda Hydrae|10.176|-12.354|3.60;Upsilon Hydrae|9.858|-14.847|4.10;Beta Hydrae|11.882|-33.908|4.30;Tau Scorpii|16.598|-28.216|2.80;Pi Scorpii|15.981|-26.114|2.90;Sigma Scorpii|16.353|-25.593|2.90;Mu Scorpii|16.864|-38.047|3.00;Zeta Scorpii|16.909|-42.362|3.60;Eta Scorpii|17.203|-43.239|3.30;Iota Scorpii|17.793|-40.127|3.00;Menkib|3.754|42.579|3.80;Kaffaljidhma|2.721|3.236|3.50;Delta Ceti|2.658|0.328|4.07;Zeta Ceti|1.857|-10.335|3.70;Theta Ceti|1.401|-8.183|3.60;Eta Ceti|1.143|-10.180|3.50;Ran|3.549|-9.458|3.70;Rana|3.720|-9.763|3.50;Phi Eridani|2.276|-51.512|3.60;Alpha Tucanae|22.308|-60.260|2.86;Beta Hydri|0.429|-77.254|2.80";

// constellations: name: chain>chain ; chain ...
var CONS = "Orion: Meissa>Betelgeuse>Alnitak>Alnilam>Mintaka>Rigel;Meissa>Bellatrix>Mintaka;Alnitak>Saiph;Betelgeuse>Bellatrix\n" +
"Ursa Major: Dubhe>Merak>Phecda>Megrez>Dubhe;Megrez>Alioth>Mizar>Alkaid\n" +
"Ursa Minor: Polaris>Yildun>Epsilon UMi>Zeta UMi>Pherkad>Kochab>Eta UMi>Zeta UMi\n" +
"Cassiopeia: Caph>Schedar>Navi>Ruchbah>Segin\n" +
"Cepheus: Alderamin>Alfirk>Errai>Iota Cephei>Zeta Cephei>Alderamin>Errai\n" +
"Draco: Eltanin>Rastaban>Nu Draconis>Grumium>Eltanin;Rastaban>Altais>Aldhibah>Eta Draconis>Edasich>Thuban\n" +
"Cygnus: Deneb>Sadr>Albireo;Delta Cygni>Sadr>Aljanah\n" +
"Lyra: Vega>Zeta Lyrae>Delta Lyrae>Sulafat>Sheliak>Zeta Lyrae\n" +
"Aquila: Tarazed>Altair>Alshain;Altair>Delta Aquilae>Lambda Aquilae;Delta Aquilae>Theta Aquilae;Tarazed>Okab\n" +
"Delphinus: Sualocin>Gamma Delphini>Delta Delphini>Rotanev>Sualocin\n" +
"Bootes: Arcturus>Izar>Delta Bootis>Nekkar>Seginus>Rho Bootis>Arcturus;Arcturus>Muphrid\n" +
"Corona Borealis: Theta CrB>Nusakan>Alphecca>Gamma CrB>Delta CrB>Epsilon CrB\n" +
"Hercules: Zeta Herculis>Eta Herculis>Pi Herculis>Epsilon Herculis>Zeta Herculis;Epsilon Herculis>Sarin>Ras Algethi;Zeta Herculis>Kornephoros\n" +
"Ophiuchus: Rasalhague>Cebalrai>Sabik>Zeta Ophiuchi>Yed Post>Yed Prior>Cebalrai\n" +
"Scorpius: Pi Scorpii>Dschubba>Acrab;Dschubba>Sigma Scorpii>Antares>Tau Scorpii>Larawag>Mu Scorpii>Zeta Scorpii>Eta Scorpii>Sargas>Iota Scorpii>Girtab>Shaula>Lesath\n" +
"Libra: Zubenelgenubi>Zubeneschamali;Brachium>Zubenelgenubi\n" +
"Virgo: Zavijava>Zaniah>Porrima>Spica;Porrima>Minelauva>Vindemiatrix;Porrima>Heze>Spica\n" +
"Leo: Regulus>Eta Leonis>Algieba>Adhafera>Rasalas;Algieba>Zosma>Denebola>Chertan>Regulus;Zosma>Chertan\n" +
"Cancer: Acubens>Asellus Australis>Altarf;Asellus Australis>Asellus Borealis\n" +
"Gemini: Castor>Mebsuta>Propus>Tejat;Pollux>Wasat>Alhena;Mebsuta>Wasat\n" +
"Taurus: Elnath>Epsilon Tauri>Delta1 Tauri>Gamma Tauri>Theta2 Tauri>Aldebaran;Aldebaran>Zeta Tauri\n" +
"Auriga: Capella>Menkalinan>Theta Aurigae>Elnath>Iota Aurigae>Capella\n" +
"Canis Major: Mirzam>Sirius>Wezen>Adhara;Wezen>Aludra;Sirius>Omicron2 CMa\n" +
"Canis Minor: Procyon>Gomeisa\n" +
"Lepus: Mu Leporis>Arneb>Nihal>Epsilon Leporis\n" +
"Columba: Phact>Wazn\n" +
"Eridanus: Cursa>Rana>Ran>Zaurak>Acamar>Phi Eridani>Achernar\n" +
"Cetus: Menkar>Kaffaljidhma>Delta Ceti>Mira>Zeta Ceti>Theta Ceti>Eta Ceti>Diphda\n" +
"Aries: Hamal>Sheratan>Mesarthim\n" +
"Perseus: Gamma Persei>Mirfak>Delta Persei>Epsilon Persei>Zeta Persei;Mirfak>Algol\n" +
"Andromeda: Alpheratz>Delta Andromedae>Mirach>Almach;Mirach>Mu Andromedae>Nu Andromedae\n" +
"Pegasus: Markab>Scheat>Alpheratz>Algenib>Markab;Markab>Homam;Scheat>Matar;Homam>Enif\n" +
"Aquarius: Albali>Sadalsuud>Sadalmelik>Sadachbia>Ancha>Skat\n" +
"Capricornus: Algedi>Dabih>Psi Capricorni>Omega Capricorni>Zeta Capricorni>Deneb Algedi>Nashira>Algedi\n" +
"Sagittarius: Alnasl>Kaus Australis>Ascella>Tau Sagittarii>Nunki>Phi Sagittarii>Kaus Borealis>Kaus Media>Alnasl;Kaus Media>Kaus Australis\n" +
"Corvus: Gienah Corvi>Algorab>Kraz>Minkar>Gienah Corvi\n" +
"Crux: Acrux>Gacrux;Mimosa>Imai\n" +
"Centaurus: Rigil Kentaurus>Hadar>Epsilon Centauri>Muhlifain;Epsilon Centauri>Zeta Centauri>Menkent;Epsilon Centauri>Eta Centauri\n" +
"Lupus: Alpha Lupi>Beta Lupi\n" +
"Carina: Canopus>Avior>Aspidiske>Miaplacidus;Aspidiske>Theta Carinae\n" +
"Vela: Regor>Suhail>Markeb>Aspidiske;Regor>Naos\n" +
"Triangulum Australe: Atria>Beta TrA>Gamma TrA>Atria\n" +
"Grus: Aldhanab>Alnair>Tiaki\n" +
"Hydra: Epsilon Hydrae>Delta Hydrae>Sigma Hydrae>Eta Hydrae>Zeta Hydrae>Epsilon Hydrae;Zeta Hydrae>Alphard>Lambda Hydrae>Upsilon Hydrae>Nu Hydrae>Beta Hydrae>Gamma Hydrae\n" +
"Canes Venatici: Cor Caroli>Chara";

var cat = null;
function catalogue() {
    if (cat) return cat;
    var stars = [], idx = {};
    STARS.split(";").forEach(function (s) {
        var p = s.split("|");
        idx[p[0]] = stars.length;
        stars.push({ name: p[0], ra: parseFloat(p[1]), dec: parseFloat(p[2]), mag: parseFloat(p[3]), con: "" });
    });
    var lines = [], missing = [];
    CONS.split("\n").forEach(function (row) {
        var k = row.indexOf(":");
        var cn = row.slice(0, k), body = row.slice(k + 1).trim();
        body.split(";").forEach(function (chain) {
            var names = chain.split(">");
            for (var i = 0; i < names.length; i++) {
                var n = names[i].trim();
                if (!(n in idx)) { missing.push(n); continue; }
                if (!stars[idx[n]].con) stars[idx[n]].con = cn;
                if (i > 0) {
                    var a = names[i - 1].trim();
                    if (a in idx) lines.push([idx[a], idx[n]]);
                }
            }
        });
    });
    cat = { stars: stars, lines: lines, missing: missing };
    return cat;
}

var D2R = Math.PI / 180;
function rev(x) { return x - Math.floor(x / 360) * 360; }
function sind(x) { return Math.sin(x * D2R); }
function cosd(x) { return Math.cos(x * D2R); }

function julian(ms) { return ms / 86400000 + 2440587.5; }

// RA/Dec of date -> alt/az for an observer (degrees, east longitude positive)
function altaz(raH, decD, jd, lat, lon) {
    var T = jd - 2451545.0;
    var gmst = rev(280.46061837 + 360.98564736629 * T);
    var ha = rev(gmst + lon - raH * 15);
    var sa = sind(decD) * sind(lat) + cosd(decD) * cosd(lat) * cosd(ha);
    var alt = Math.asin(Math.max(-1, Math.min(1, sa))) / D2R;
    var az = Math.atan2(-cosd(decD) * sind(ha), sind(decD) * cosd(lat) - cosd(decD) * sind(lat) * cosd(ha)) / D2R;
    return { alt: alt, az: rev(az) };
}

function precess(raH, decD, yrs) {
    var a = raH * 15 * D2R, d = decD * D2R;
    var dra = (3.075 + 1.336 * Math.sin(a) * Math.tan(d)) * yrs / 3600;      // hours
    var ddec = 20.04 * Math.cos(a) * yrs / 3600;                              // degrees
    return { ra: raH + dra, dec: decD + ddec };
}

function kepler(M, e) {
    var E = M + (180 / Math.PI) * e * sind(M) * (1 + e * cosd(M));
    for (var i = 0; i < 12; i++) {
        var dE = (E - (180 / Math.PI) * e * sind(E) - M) / (1 - e * cosd(E));
        E -= dE; if (Math.abs(dE) < 1e-7) break;
    }
    return E;
}

var EL = {
    Mercury: function (d) { return [48.3313 + 3.24587e-5 * d, 7.0047 + 5.00e-8 * d, 29.1241 + 1.01444e-5 * d, 0.387098, 0.205635 + 5.59e-10 * d, 168.6562 + 4.0923344368 * d]; },
    Venus: function (d) { return [76.6799 + 2.46590e-5 * d, 3.3946 + 2.75e-8 * d, 54.8910 + 1.38374e-5 * d, 0.723330, 0.006773 - 1.302e-9 * d, 48.0052 + 1.6021302244 * d]; },
    Mars: function (d) { return [49.5574 + 2.11081e-5 * d, 1.8497 - 1.78e-8 * d, 286.5016 + 2.92961e-5 * d, 1.523688, 0.093405 + 2.516e-9 * d, 18.6021 + 0.5240207766 * d]; },
    Jupiter: function (d) { return [100.4542 + 2.76854e-5 * d, 1.3030 - 1.557e-7 * d, 273.8777 + 1.64505e-5 * d, 5.20256, 0.048498 + 4.469e-9 * d, 19.8950 + 0.0830853001 * d]; },
    Saturn: function (d) { return [113.6634 + 2.38980e-5 * d, 2.4886 - 1.081e-7 * d, 339.3939 + 2.97661e-5 * d, 9.55475, 0.055546 - 9.499e-9 * d, 316.9670 + 0.0334442282 * d]; }
};

// heliocentric ecliptic rectangular coordinates of a planet (with Jupiter/Saturn perturbations)
function helio(name, d) {
    var el = EL[name](d), N = el[0], i = el[1], w = el[2], a = el[3], e = el[4], M = rev(el[5]);
    var E = kepler(M, e);
    var xv = a * (cosd(E) - e), yv = a * Math.sqrt(1 - e * e) * sind(E);
    var v = Math.atan2(yv, xv) / D2R, r = Math.sqrt(xv * xv + yv * yv);
    var vw = v + w;
    var xh = r * (cosd(N) * cosd(vw) - sind(N) * sind(vw) * cosd(i));
    var yh = r * (sind(N) * cosd(vw) + cosd(N) * sind(vw) * cosd(i));
    var zh = r * sind(vw) * sind(i);
    var lon = Math.atan2(yh, xh) / D2R, lat = Math.atan2(zh, Math.sqrt(xh * xh + yh * yh)) / D2R;
    if (name === "Jupiter" || name === "Saturn") {
        var Mj = rev(19.8950 + 0.0830853001 * d), Ms = rev(316.9670 + 0.0334442282 * d);
        if (name === "Jupiter")
            lon += -0.332 * sind(2 * Mj - 5 * Ms - 67.6) - 0.056 * sind(2 * Mj - 2 * Ms + 21) + 0.042 * sind(3 * Mj - 5 * Ms + 21)
                 - 0.036 * sind(Mj - 2 * Ms) + 0.022 * cosd(Mj - Ms) + 0.023 * sind(2 * Mj - 3 * Ms + 52) - 0.016 * sind(Mj - 5 * Ms - 69);
        else {
            lon += 0.812 * sind(2 * Mj - 5 * Ms - 67.6) - 0.229 * cosd(2 * Mj - 4 * Ms - 2) + 0.119 * sind(Mj - 2 * Ms - 3)
                 + 0.046 * sind(2 * Mj - 6 * Ms - 69) + 0.014 * sind(Mj - 3 * Ms + 32);
            lat += -0.020 * cosd(2 * Mj - 4 * Ms - 2) + 0.018 * sind(2 * Mj - 6 * Ms - 49);
        }
        var rr = Math.sqrt(xh * xh + yh * yh + zh * zh);
        xh = rr * cosd(lat) * cosd(lon); yh = rr * cosd(lat) * sind(lon); zh = rr * sind(lat);
    }
    return [xh, yh, zh];
}

function sunEcl(d) {
    var w = 282.9404 + 4.70935e-5 * d, e = 0.016709 - 1.151e-9 * d, M = rev(356.0470 + 0.9856002585 * d);
    var E = kepler(M, e);
    var xv = cosd(E) - e, yv = Math.sqrt(1 - e * e) * sind(E);
    var v = Math.atan2(yv, xv) / D2R, r = Math.sqrt(xv * xv + yv * yv);
    var lon = rev(v + w);
    return { lon: lon, r: r, x: r * cosd(lon), y: r * sind(lon), M: M, L: rev(w + M) };
}

function eclToEq(x, y, z, d) {
    var ecl = 23.4393 - 3.563e-7 * d;
    var xe = x, ye = y * cosd(ecl) - z * sind(ecl), ze = y * sind(ecl) + z * cosd(ecl);
    var ra = rev(Math.atan2(ye, xe) / D2R) / 15;
    var dec = Math.atan2(ze, Math.sqrt(xe * xe + ye * ye)) / D2R;
    return { ra: ra, dec: dec, dist: Math.sqrt(x * x + y * y + z * z) };
}

function moonPos(d, sun) {
    var N = rev(125.1228 - 0.0529538083 * d), i = 5.1454, w = rev(318.0634 + 0.1643573223 * d), a = 60.2666, e = 0.0549, M = rev(115.3654 + 13.0649929509 * d);
    var E = kepler(M, e);
    var xv = a * (cosd(E) - e), yv = a * Math.sqrt(1 - e * e) * sind(E);
    var v = Math.atan2(yv, xv) / D2R, r = Math.sqrt(xv * xv + yv * yv), vw = v + w;
    var xh = r * (cosd(N) * cosd(vw) - sind(N) * sind(vw) * cosd(i));
    var yh = r * (sind(N) * cosd(vw) + cosd(N) * sind(vw) * cosd(i));
    var zh = r * sind(vw) * sind(i);
    var lon = Math.atan2(yh, xh) / D2R, lat = Math.atan2(zh, Math.sqrt(xh * xh + yh * yh)) / D2R;
    var Ms = sun.M, Mm = M, Lm = rev(N + w + M), Ls = sun.L, D = Lm - Ls, F = Lm - N;
    lon += -1.274 * sind(Mm - 2 * D) + 0.658 * sind(2 * D) - 0.186 * sind(Ms) - 0.059 * sind(2 * Mm - 2 * D) - 0.057 * sind(Mm - 2 * D + Ms)
         + 0.053 * sind(Mm + 2 * D) + 0.046 * sind(2 * D - Ms) + 0.041 * sind(Mm - Ms) - 0.035 * sind(D) - 0.031 * sind(Mm + Ms)
         - 0.015 * sind(2 * F - 2 * D) + 0.011 * sind(Mm - 4 * D);
    lat += -0.173 * sind(F - 2 * D) - 0.055 * sind(Mm - F - 2 * D) - 0.046 * sind(Mm + F - 2 * D) + 0.033 * sind(F + 2 * D) + 0.017 * sind(2 * Mm + F);
    r += -0.58 * cosd(Mm - 2 * D) - 0.46 * cosd(2 * D);
    var x = r * cosd(lat) * cosd(lon), y = r * cosd(lat) * sind(lon), z = r * sind(lat);
    var q = eclToEq(x, y, z, d);
    q.lon = rev(lon); q.distER = r;
    return q;
}

// Sun, Moon, planet and moon phase names are shown via root.t() in NightSky.qml (star names are not translated):
// t: "Sun"  // t: "Moon"  // t: "Mercury"  // t: "Venus"  // t: "Mars"  // t: "Jupiter"  // t: "Saturn"
// t: "New moon"  // t: "Waxing crescent"  // t: "First quarter"  // t: "Waxing gibbous"
// t: "Full moon"  // t: "Waning gibbous"  // t: "Last quarter"  // t: "Waning crescent"
var PLANET_INFO = {
    Mercury: { mag: 0.0, col: "#555555" }, Venus: { mag: -4.0, col: "#e09a00" }, Mars: { mag: 0.5, col: "#d4141c" },
    Jupiter: { mag: -2.0, col: "#1f5fbf" }, Saturn: { mag: 0.7, col: "#8a6a00" }
};

var CARD = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"];
function compass(az) { return CARD[Math.round(az / 22.5) % 16]; }

// ms: time in ms since epoch (UTC). Returns everything needed to plot.
function compute(ms, lat, lon) {
    var jd = julian(ms), d = jd - 2451543.5, yrs = (jd - 2451545.0) / 365.25;
    var c = catalogue();
    var stars = c.stars.map(function (s) {
        var p = precess(s.ra, s.dec, yrs), h = altaz(p.ra, p.dec, jd, lat, lon);
        return { name: s.name, mag: s.mag, con: s.con, alt: h.alt, az: h.az };
    });
    var sun = sunEcl(d);
    var se = eclToEq(sun.x, sun.y, 0, d);
    var sh = altaz(se.ra, se.dec, jd, lat, lon);
    var bodies = [];
    var moon = moonPos(d, sun);
    var mh = altaz(moon.ra, moon.dec, jd, lat, lon);
    var par = Math.asin(1 / moon.distER) / D2R;
    mh.alt -= par * cosd(mh.alt);
    var elong = rev(moon.lon - sun.lon);
    var illum = (1 - cosd(elong)) / 2;
    var moonO = { name: "Moon", kind: "moon", mag: -10, alt: mh.alt, az: mh.az, illum: illum, elong: elong, col: "#000000" };
    var planets = Object.keys(EL).map(function (n) {
        var hp = helio(n, d);
        var q = eclToEq(hp[0] + sun.x, hp[1] + sun.y, hp[2], d);
        var h = altaz(q.ra, q.dec, jd, lat, lon);
        return { name: n, kind: "planet", mag: PLANET_INFO[n].mag, col: PLANET_INFO[n].col, alt: h.alt, az: h.az, dist: q.dist };
    });
    return { stars: stars, lines: c.lines, sun: { name: "Sun", kind: "sun", mag: -26, alt: sh.alt, az: sh.az, ra: se.ra, dec: se.dec }, moon: moonO, planets: planets };
}

function moonPhaseName(elong) {
    var e = elong;
    if (e < 10 || e >= 350) return "New moon";
    if (e < 80) return "Waxing crescent";
    if (e < 100) return "First quarter";
    if (e < 170) return "Waxing gibbous";
    if (e < 190) return "Full moon";
    if (e < 260) return "Waning gibbous";
    if (e < 280) return "Last quarter";
    return "Waning crescent";
}
