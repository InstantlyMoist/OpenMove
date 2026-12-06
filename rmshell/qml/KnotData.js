.pragma library
// Knot reference. Diagrams are simple schematics in a 200 x 200 box.
// Stroke kinds: "r" rope, "s" standing part, "w" working end (drawn in red).

// Points along an ellipse from angle a0 to a1 (degrees), n segments.
function ell(cx, cy, rx, ry, a0, a1, n) {
    var pts = [], steps = n || 24;
    for (var i = 0; i <= steps; i++) {
        var a = (a0 + (a1 - a0) * i / steps) * Math.PI / 180;
        pts.push([+(cx + rx * Math.cos(a)).toFixed(1), +(cy + ry * Math.sin(a)).toFixed(1)]);
    }
    return pts;
}

var KNOTS = [
  { name: "Overhand", use: "A simple stopper on a rope end so it cannot slip through a hole or block.",
    steps: ["Make a loop in the rope.", "Pass the working end (the tail) up through the loop.", "Pull both ends to tighten. Leave a tail of several centimetres."],
    strokes: [{ k: "r", p: ell(90, 90, 60, 50, -90, 270) }, { k: "w", p: [[90, 40], [150, 60], [170, 130], [120, 160]] }, { k: "s", p: [[60, 180], [170, 180]] }] },

  { name: "Figure-eight stopper", use: "A stopper that is bulkier and easier to untie than an overhand; common on climbing ropes.",
    steps: ["Make a loop with the rope, the end lying over the standing part.", "Take the working end behind the standing part.", "Bring it back down through the loop you made.", "Pull the ends to set the knot against the loop."],
    strokes: [{ k: "r", p: ell(100, 100, 70, 45, 0, 360) }, { k: "w", p: [[40, 100], [20, 160], [100, 185], [160, 150]] }, { k: "s", p: [[10, 60], [190, 60]] }] },

  { name: "Reef (square)", use: "Joins two ropes of the same thickness, for example to tie a bandage or a sail reef.",
    steps: ["Pass the right end over the left end and tuck it under.", "Pass the left end over the right end and tuck it under.", "Pull both standing parts to tighten.", "Do not use on ropes of different sizes or on slippery ropes; use a sheet bend instead."],
    strokes: [{ k: "s", p: [[20, 60], [180, 140]] }, { k: "w", p: [[20, 140], [180, 60]] }, { k: "r", p: [[90, 100], [110, 100]] }] },

  { name: "Bowline", use: "A fixed loop that will not slip or tighten, used for rescue, mooring and tying to a post.",
    steps: ["Make a small loop in the standing part, the working end passing up through it.", "Bring the working end up through the small loop from below (the rabbit comes out of the hole).", "Pass it around the back of the standing part.", "Take it back down through the small loop.", "Pull the standing part and the loop apart to set the knot."],
    strokes: [{ k: "r", p: ell(120, 100, 55, 40, 0, 360) }, { k: "s", p: [[10, 170], [190, 170]] }, { k: "w", p: [[80, 110], [60, 60], [40, 100], [40, 170]] }] },

  { name: "Sheet bend", use: "Joins two ropes of different thicknesses, or a rope to a loop.",
    steps: ["Make a bight (a loop) in the thicker rope.", "Pass the thin rope end up through the bight from below.", "Take it around behind both parts of the bight.", "Tuck the end under itself, then pull both ropes tight."],
    strokes: [{ k: "s", p: ell(100, 100, 65, 45, 180, 360) }, { k: "w", p: [[30, 170], [100, 150], [170, 170]] }, { k: "r", p: [[60, 40], [110, 170]] }] },

  { name: "Clove hitch", use: "A quick hitch to attach a rope to a pole, post or ring. Slips if the load changes direction; add a half hitch to secure it.",
    steps: ["Pass the rope around the post.", "Cross over the first turn, going around the post again.", "Pass the end under the last turn and pull both ends tight."],
    strokes: [{ k: "s", p: [[100, 10], [100, 190]] }, { k: "r", p: [[40, 60], [160, 80]] }, { k: "r", p: [[40, 120], [160, 140]] }, { k: "w", p: [[160, 80], [120, 120], [40, 150]] }] },

  { name: "Round turn and two half hitches", use: "Tying off to a post or ring, for example to moor a boat or tie a horse.",
    steps: ["Take the rope around the post, making a full turn.", "Cross over the standing part and wrap the end around it (first half hitch).", "Repeat the wrap for a second half hitch.", "Pull tight so the hitches sit against each other."],
    strokes: [{ k: "s", p: [[100, 10], [100, 190]] }, { k: "r", p: ell(100, 100, 55, 35, 0, 360) }, { k: "w", p: [[150, 110], [40, 140], [110, 160]] }] },

  { name: "Taut-line hitch", use: "An adjustable loop that holds a tent guy line tight and can be slid to tune tension.",
    steps: ["Pass the working end around the anchor (a peg or tree).", "Wrap the end twice around the standing part, moving away from the anchor.", "Tuck the end back through the loop beside the anchor turn.", "Slide the hitch along the line to adjust, then pull tight."],
    strokes: [{ k: "s", p: [[20, 110], [180, 110]] }, { k: "r", p: ell(60, 80, 25, 25, 0, 360) }, { k: "w", p: [[80, 120], [120, 96], [130, 130], [90, 140]] }] },

  { name: "Trucker's hitch", use: "Tightens a load or a rope between two anchors with roughly 2 or 3 times the force you apply.",
    steps: ["Tie a bowline or other fixed loop at one anchor.", "Run the rope through the other anchor, leaving a free end.", "Form a loop in the rope near the anchor.", "Pass the working end through that loop and pull hard; the loop acts as a pulley.", "Lock it with two half hitches around the anchor."],
    strokes: [{ k: "s", p: [[10, 100], [190, 100]] }, { k: "r", p: ell(100, 120, 30, 25, 0, 360) }, { k: "w", p: [[130, 120], [170, 160], [120, 180]] }] },

  { name: "Timber hitch", use: "Drags a log, pole or length of timber by one end.",
    steps: ["Pass the rope once around the log.", "Take the end around the standing part and twist it back under the rope.", "Wrap the working end several times around the standing part.", "Pull the standing part to lock the hitch against the log."],
    strokes: [{ k: "r", p: ell(100, 60, 70, 25, 0, 360) }, { k: "s", p: [[100, 85], [100, 190]] }, { k: "w", p: [[40, 80], [60, 130], [140, 140], [150, 170]] }] },

  { name: "Prusik", use: "A friction hitch on a rope that grips when loaded and slides when released, for climbing or as a backup.",
    steps: ["Wrap the cord around the main rope three times.", "Pass the loose end through the loop it formed, from the same side.", "Tighten the wraps so they sit neatly side by side.", "Test: the hitch should slide freely one way and grip when loaded."],
    strokes: [{ k: "s", p: [[100, 10], [100, 190]] }, { k: "r", p: ell(100, 100, 40, 14, 0, 360) }, { k: "w", p: [[60, 100], [140, 90], [60, 110], [140, 100], [70, 120], [130, 110]] }] },

  { name: "Double fisherman's", use: "Joins two lines, especially fishing line, into a strong, compact knot.",
    steps: ["Lay the two ends side by side, overlapping about 15 cm.", "Wrap one end around the other line 4 to 5 times, and pass it back through the middle.", "Repeat with the other end, wrapping the opposite way.", "Pull the two central knots together, then pull the ends to tighten."],
    strokes: [{ k: "s", p: [[10, 100], [90, 100]] }, { k: "s", p: [[110, 100], [190, 100]] }, { k: "w", p: [[80, 80], [120, 120], [80, 120], [120, 80]] }] }
];
