import QtQuick
// "New game" button that asks twice when Settings › Apps & games › "Confirm new game" is on
// and a game is in progress:  NewBtn { caption: "New deal"; busy: moves > 0 && !won; onConfirmed: newGame() }
Btn {
    id: nb
    property string caption: root.t("New game")
    property bool busy: false
    property bool armed: false
    signal confirmed
    label: armed ? root.t("Sure?") : caption
    filled: armed || (filledWhen)
    property bool filledWhen: false
    Timer { id: disarm; interval: 3000; onTriggered: nb.armed = false }
    onClicked: {
        if (!armed && busy && root.setting("games.confirmNew", false) === true) { armed = true; disarm.restart(); return }
        armed = false; disarm.stop(); confirmed()
    }
}
