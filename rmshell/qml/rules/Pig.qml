import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Be the first to reach 100 points. You play against Rook, the bot. Turns alternate."),
        "",
        root.t("<b>Your turn.</b> Roll the dice as many times as you like. Each roll adds to your <b>turn total</b>. At any point you may <b>Hold</b> to bank the turn total into your score and end your turn."),
        "",
        root.t("<b>The catch.</b> If you roll a 1, your turn ends immediately and the whole turn total is lost. Your banked score is safe."),
        "",
        root.t("<b>Two-dice variant.</b> Roll two dice and add them together. Rolling one 1 ends the turn and loses the turn total, as above. Rolling <b>double 1s</b> (snake eyes) is a pig out: you lose your whole banked score too."),
        "",
        root.t("<b>Modes.</b> One die is the classic game. Two dice is faster and riskier. The mode can only be changed between games."),
        "",
        root.t("<b>Rook.</b> The bot rolls until its turn total reaches about 20 (25 with two dice). It plays a little bolder when you are well ahead, and it always holds when a banked turn would finish the game."),
        "",
        root.t("<b>Tips.</b> Odds of rolling a 1 are 1 in 6 per die. Keep rolling while the turn total is small and the score is far from 100. Bank early when you are close to winning, or when you have a big turn total at risk.")
    ].join("\n")
}
