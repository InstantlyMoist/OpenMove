.pragma library
// The 18 holes of Mini Golf. The course is 858 x 1000 px, y down, and every hole is static.
//   par    strokes an expert needs: never more than one above what the Hint button's shot sequence takes (tests/minigolf.test.js checks)
//   tee    where the ball starts; cup  the hole (radius 20)
//   wall   closed polygons [x0, y0, x1, y1, ...]: the first is the fairway outline, the others are obstacles; every edge bounces
//   sand   polygons that slow the ball; water  polygons that cost a stroke
//   slope  [polygon, ax, ay]: pushes the ball ax, ay px/s^2
//   bump   [x, y, radius] round bumpers
function R(x, y, w, h) { return [x, y, x + w, y, x + w, y + h, x, y + h] }

var HOLES = [
    // 1  straight lane
    { par: 2, tee: [430, 880], cup: [430, 160], wall: [R(300, 40, 260, 920), R(300, 600, 200, 30), R(360, 340, 200, 30)] },
    // 2  dogleg to the right
    { par: 2, tee: [190, 880], cup: [700, 200], wall: [[80, 960, 300, 960, 300, 300, 780, 300, 780, 100, 80, 100]] },
    // 3  sand across the lane, a clear strip on the right
    { par: 3, tee: [430, 900], cup: [430, 150], wall: [R(200, 40, 460, 920), R(200, 290, 380, 30)], sand: [R(200, 450, 360, 200)] },
    // 4  water with a bridge in the middle
    { par: 3, tee: [430, 900], cup: [430, 150], wall: [R(250, 40, 360, 920), R(380, 300, 100, 30)], water: [R(250, 440, 115, 120), R(475, 440, 135, 120)] },
    // 5  bumpers
    { par: 3, tee: [430, 900], cup: [430, 130], wall: [R(120, 40, 620, 920), R(380, 200, 100, 30)],
      bump: [[300, 520, 48], [560, 520, 48], [430, 380, 48], [430, 660, 48], [210, 300, 40], [650, 300, 40]] },
    // 6  the S
    { par: 4, tee: [130, 880], cup: [730, 240],
      wall: [[60, 800, 60, 960, 800, 960, 800, 480, 220, 480, 220, 320, 800, 320, 800, 160, 60, 160, 60, 640, 640, 640, 640, 800]] },
    // 7  island green behind water
    { par: 3, tee: [430, 900], cup: [430, 350], wall: [R(100, 40, 660, 920), R(400, 440, 60, 24)],
      water: [R(250, 200, 360, 80), R(250, 280, 80, 140), R(530, 280, 80, 140), R(250, 420, 110, 80), R(500, 420, 110, 80)] },
    // 8  a wall hides the cup
    { par: 2, tee: [430, 900], cup: [430, 200], wall: [R(100, 40, 660, 920), R(250, 440, 360, 60), R(100, 660, 420, 30), R(340, 300, 420, 30)] },
    // 9  a slope pushes towards the water
    { par: 3, tee: [430, 900], cup: [430, 150], wall: [R(250, 40, 360, 920), R(250, 240, 260, 30), R(360, 460, 250, 30)], water: [R(540, 340, 70, 320)],
      slope: [[R(250, 340, 290, 320), 450, 0]] },
    // 10 funnel
    { par: 2, tee: [430, 880], cup: [430, 160], wall: [[100, 960, 760, 960, 760, 700, 560, 450, 560, 100, 300, 100, 300, 450, 100, 700], R(300, 300, 180, 30), R(380, 180, 180, 30)] },
    // 11 sand and bumpers across the field
    { par: 3, tee: [150, 900], cup: [710, 130], wall: [R(100, 40, 660, 920)],
      sand: [R(100, 300, 200, 200), R(560, 560, 200, 200)], bump: [[330, 640, 45], [560, 400, 45], [250, 330, 40]] },
    // 12 dogleg to the left, sand strip and a corner pond
    { par: 3, tee: [670, 880], cup: [160, 200], wall: [[560, 960, 780, 960, 780, 100, 80, 100, 80, 300, 560, 300]],
      sand: [R(300, 100, 80, 200)], water: [R(690, 100, 90, 80)] },
    // 13 pinball
    { par: 3, tee: [430, 900], cup: [430, 130], wall: [R(60, 40, 740, 920), R(380, 200, 100, 30)],
      bump: [[200, 300, 36], [430, 300, 36], [660, 300, 36], [315, 450, 36], [545, 450, 36],
             [200, 600, 36], [430, 600, 36], [660, 600, 36], [315, 750, 36], [545, 750, 36]] },
    // 14 horseshoe
    { par: 2, tee: [190, 880], cup: [670, 880], wall: [[60, 960, 320, 960, 320, 320, 540, 320, 540, 960, 800, 960, 800, 100, 60, 100]] },
    // 15 river with two bridges, and a slope that pushes back
    { par: 3, tee: [430, 920], cup: [430, 130], wall: [R(100, 40, 660, 920)],
      water: [R(100, 480, 110, 100), R(300, 480, 260, 100), R(650, 480, 110, 100)], slope: [[R(100, 580, 660, 260), 0, 350]] },
    // 16 chicane
    { par: 3, tee: [130, 880], cup: [700, 160], wall: [R(60, 60, 740, 900), R(60, 740, 560, 40), R(300, 520, 500, 40), R(60, 300, 560, 40)] },
    // 17 diamond
    { par: 2, tee: [430, 830], cup: [430, 150], wall: [[430, 40, 810, 500, 430, 960, 50, 500], [430, 380, 520, 500, 430, 620, 340, 500], R(270, 230, 200, 24), R(390, 320, 200, 24)] },
    // 18 finale: pond, sand, bumpers and a wall behind the cup
    { par: 3, tee: [430, 900], cup: [430, 120], wall: [R(60, 60, 740, 900), R(330, 200, 200, 30)],
      water: [R(250, 400, 360, 200)], sand: [R(60, 640, 190, 160), R(610, 200, 190, 160)], bump: [[150, 300, 40], [710, 300, 40]] }
]

if (typeof module !== "undefined") module.exports = { HOLES: HOLES }
