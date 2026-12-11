import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Draw a route from the top-left corner to the green square at the bottom-right, as fast as you can."),
        "",
        root.t("<b>The maze.</b> Every maze is perfect: every square can be reached, there are no loops and exactly one route between any two squares. Walls are the black lines. You can never walk through one."),
        "",
        root.t("<b>Drawing.</b> Put the pen (or a finger) on the red dot and draw your route through the corridors. The line follows you square by square and will not cross a wall. Lift the pen whenever you like, then carry on from the end of the line. Draw back over your own line to erase it, or start a stroke anywhere on the line to cut it there. <b>Undo</b> takes back the last few squares, <b>Clear line</b> starts over."),
        "",
        root.t("<b>Arrows.</b> Prefer buttons? Tap Arrows to show four arrow keys over the bottom of the maze."),
        "",
        root.t("<b>Timer.</b> The clock starts on your first step and stops when you reach the green square. Steps and time are shown above the maze."),
        "",
        root.t("<b>Sizes.</b> Small 9 × 9, Medium 13 × 13 and Large 19 × 19. Tap Size to change. Your best time is kept for each size."),
        "",
        root.t("<b>Show path.</b> Draws the shortest route in blue dots. It helps when you are stuck, but a run that used it does not count for a best time."),
        "",
        root.t("<b>Tips.</b> Look at the goal first: a route that heads down and right is more likely to be promising. Dead ends are common in a perfect maze, so when a corridor closes off, go back to the last junction instead of searching every square. Large mazes reward a steady wall-following habit over guessing.")
    ].join("\n")
}
