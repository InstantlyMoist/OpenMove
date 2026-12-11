import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Get three of your marks in a row, horizontally, vertically or diagonally on a 3x3 grid."),
        "",
        root.t("<b>Setup.</b> An empty 3x3 board. You are the crosses (x) and move first; the tablet plays noughts (o)."),
        "",
        root.t("<b>Turn.</b> Players alternate placing one mark in an empty square."),
        "",
        root.t("<b>Winning.</b> The first to make three in a row wins. If all nine squares are full with no line, it is a draw."),
        "",
        root.t("<b>How to play here.</b> Tap an empty square to place your cross; the tablet replies instantly. The top shows your wins, draws and the tablet's wins across games. The \"Level\" button switches between \"unbeatable\" (perfect play: the best you can do is draw) and \"easy\" (the tablet plays randomly about half the time); changing level starts a fresh game. \"New game\" clears the board and keeps the scores."),
        "",
        root.t("<b>Tips.</b> Start in a corner or the centre. If the opponent takes the centre, take a corner. Look for a move that creates two lines of two at once (a fork). Always block when the opponent has two in a row.")
    ].join("\n")
}
