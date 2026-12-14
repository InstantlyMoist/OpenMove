import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Three games.</b> Options › Game picks Backgammon (the default), or Plakoto or Fevga, the two Greek games, each explained below. All three are played on the same board with two dice, you are white and the tablet is black. A change counts from the next game."),
        "",
        root.t("<b>Backgammon: goal.</b> Move all 15 of your checkers around the board into your home board and bear them off (remove them) before the opponent does."),
        "",
        root.t("<b>Backgammon: board and setup.</b> 24 points (triangles) in four quarters of 6, with a middle bar. You move from your starting side round to your home quarter, the bottom-right, then off. Black moves the opposite way. Each side starts with 2 checkers on the 24-point, 5 on the 13-point, 3 on the 8-point and 5 on the 6-point (counted from the player's own point of view)."),
        "",
        root.t("<b>Backgammon: a turn.</b> Roll two dice. Move checkers by the number on each die, one die per move. You may move one checker both numbers or two different checkers. Doubles give four moves of that number. You must use as many dice as you can; if only one die can be played you must play the larger one. If you cannot move at all you lose the turn."),
        "",
        root.t("<b>Backgammon: blocking and hitting.</b> You may land on an empty point, on one of your own, or on a point holding a single enemy checker (a blot). Landing on a blot <b>hits</b> it and it goes onto the bar. A point with two or more enemy checkers is blocked. If you have checkers on the bar you must re-enter them first, moving in from the opponent's home board by the die value, before moving anything else."),
        "",
        root.t("<b>Bearing off (all three games).</b> Only when all 15 of your checkers are in your home board (the last quarter of your way round, bottom-right for you) can you start bearing off. A die matching a checker's distance removes it. If there is no checker that far away, a larger die may remove the checker farthest from the end. The first to bear off all 15 wins."),
        "",
        root.t("<b>Backgammon: scoring.</b> A win counts 1 point. There is no doubling cube, gammon or backgammon."),
        "",
        root.t("<b>Plakoto: setup and movement.</b> All 15 checkers of each side start stacked on one corner point: yours on the top-right, the tablet's on the bottom-right. You move along the same route as in backgammon. There is no bar and nothing is hit."),
        "",
        root.t("<b>Plakoto: pinning.</b> You may land on a point holding a single enemy checker: it is <b>pinned</b> (shown at the bottom of the stack with an amber ring). A pinned checker cannot move until all the checkers on top of it have left, and the pinned side may not land on that point. A point with two or more enemy checkers is blocked. You may add more checkers to a point where you have pinned one."),
        "",
        root.t("<b>Plakoto: scoring.</b> The first to bear off all 15 wins 1 point, or 2 points (a mars) if the loser has not borne off a single checker. If you pin the opponent's last checker on its own starting point (the \"mother\") the game ends at once and you win 2 points."),
        "",
        root.t("<b>Fevga: setup and movement.</b> All 15 checkers of each side start on one corner: yours on the top-right, the tablet's on the bottom-left. Both sides travel anticlockwise round the same 24 points: you along the top to the left, then back along the bottom to your home quarter in the bottom-right; the tablet along the bottom to the right, then along the top to its home quarter in the top-left. A point can only hold one side's checkers: you may land on an empty point or one of your own, never on the opponent's, and nothing is hit."),
        "",
        root.t("<b>Fevga: restrictions.</b> (1) You may not take a second checker off your starting point until your first checker has passed the opponent's starting point. (2) You may not make a block of six of your points in a row unless at least one opposing checker is already past it (or off). If no move is allowed the turn is lost. As in backgammon you must use as many dice as you can, and the larger die if only one can be played."),
        "",
        root.t("<b>Fevga: scoring.</b> The first to bear off all 15 wins 1 point, or 2 points (a mars) if the loser has not borne off a single checker."),
        "",
        root.t("<b>How to play here.</b> Tap a checker you want to move (it highlights) and then tap an amber target marker. In backgammon tap the bar to select a hit checker. Tap the \"Bear off\" box when a bear-off is legal. Only legal checkers and moves can be selected, and the app forces you to use the maximum number of dice. \"Undo\" resets your move for the turn. The line above the board shows \"pips\" (distance remaining) and checkers off. Dice that are used turn faded. \"Hint\" rings the move the tablet would play for you."),
        "",
        root.t("<b>Options.</b> <b>Game</b>: Backgammon (default), Plakoto or Fevga, from the next game. <b>Computer level</b>: Easy plays loosely, Normal is the default, Hard looks at the best replies to its few best turns. <b>Computer speed</b>: Instant, Short pause (default) or Slow, the wait between the tablet's moves. <b>Roll my dice for me</b> (on by default): your dice roll by themselves at the start of your turn; off, tap Roll. <b>Play a single legal move for me</b> (on): when only one move is possible it is played for you. <b>Pass for me when I can't move</b> (on): a turn with no legal move is passed by itself; off, tap Pass."),
        "",
        root.t("<b>Tips.</b> In backgammon make points (two or more checkers together) and avoid leaving single checkers within reach. In Plakoto keep your checkers in pairs and try to pin the opponent's stragglers. In Fevga take the points just ahead of the opponent's checkers to slow them down.")
    ].join("\n")
}
