import QtQuick
import "MusicSamples.js" as MS
// Music: play the MP3s in the music folder on Bluetooth headphones or a speaker. The audio itself is the
// C++ `player` object (absent when the audio add-on isn't installed: then this page only explains that).
Item {
    id: mu
    readonly property var pl: typeof player !== "undefined" ? player : null
    readonly property bool ok: pl !== null && pl.available
    readonly property bool btOn: bt.state === "on"
    readonly property var tracks: ok && pl.tracks ? pl.tracks : []
    readonly property bool isMusic: ok && pl.source === "music"
    readonly property bool playing: ok && pl.state === "playing"
    readonly property bool active: ok && (pl.state === "playing" || pl.state === "paused" || pl.state === "loading")
    readonly property var dl: ok ? pl.downloading : null
    readonly property int perPage: 8
    readonly property int pages: Math.max(1, Math.ceil(tracks.length / perPage))
    property int pageNo: 0
    readonly property real shownPos: ok ? Math.floor(pl.position / 5) * 5 : 0   // coarse, so the bar and clock repaint every 5 s, not every second
    readonly property var rows: tracks.slice(pageNo * perPage, pageNo * perPage + perPage)

    Component.onCompleted: if (ok && pl.index >= 0) pageNo = Math.floor(pl.index / perPage)
    onPagesChanged: if (pageNo >= pages) pageNo = pages - 1
    Connections { target: root; function onPageTurn(d) { mu.pageNo = Math.max(0, Math.min(mu.pages - 1, mu.pageNo + d)) } }

    function mmss(s) {
        s = Math.max(0, Math.floor(s || 0))
        var m = Math.floor(s / 60), r = s % 60
        return m + ":" + (r < 10 ? "0" : "") + r
    }
    function sizeMB(b) { return b ? (b / 1048576).toFixed(1) + " MB" : "" }

    AppHeader { id: hd; title: root.t("Music")
        note: !mu.ok ? "" : (mu.tracks.length === 1 ? root.t("1 SONG") : root.t("%1 SONGS", mu.tracks.length)) }

    // ── the add-on is missing ──
    Column {
        visible: !mu.ok; y: hd.height + 60; width: 858; spacing: 28
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(48); font.weight: Font.DemiBold
               text: root.t("Bluetooth audio isn't installed") }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28); color: "#444"; lineHeight: 1.15
               text: root.t("Music plays on Bluetooth headphones or a speaker. That needs a separate download: about 55 MB over Wi-Fi, 165 MB on the tablet.") }
        Btn { width: 520; height: 96; size: 30; filled: true; dim: bt.audioBusy
              label: bt.audioBusy ? root.t("Installing…") : root.t("Install headphone audio"); onClicked: if (!bt.audioBusy) bt.installAudio() }
        Text { visible: bt.audioProgress !== ""; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); text: root.t(bt.audioProgress) }
        // progress messages from bt (C++):
        // t: "Looking for the download…"
        // t: "Downloading %1 of %2 MB"
        // t: "Downloading %1 MB"
        // t: "Unpacking…"
        // t: "Headphone audio is installed."
        // t: "No audio download found for this version of OpenMove."
        // t: "Not enough free space on the tablet (about 300 MB is needed)."
        // t: "The download is damaged (checksum mismatch). Nothing was installed. Try again."
        // t: "Download failed: %1"
        // t: "Couldn't reach GitHub: %1"
    }

    Column {
        id: topCol
        visible: mu.ok; y: hd.height + 8; width: 858; spacing: 18

        // ── why there is no sound ──
        Rectangle {
            visible: !mu.btOn || !(mu.ok && mu.pl.headphones); width: 858; height: 100; radius: 14; color: "black"
            Text { x: 24; width: 520; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.WordWrap; color: "white"
                   font.family: root.sans; font.pixelSize: root.fs(25); font.weight: Font.DemiBold; maximumLineCount: 2; elide: Text.ElideRight
                   text: !mu.btOn ? root.t("Bluetooth is off. Turn it on to play music on headphones or a speaker.")
                                  : root.t("Connect Bluetooth headphones or a speaker: Settings › Bluetooth") }
            Rectangle { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                        width: 270; height: 72; radius: 12; color: "white"
                Text { anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Bold
                       text: !mu.btOn ? (bt.state === "starting" ? root.t("Starting…") : root.t("Turn on")) : root.t("Bluetooth ›") }
                MouseArea { anchors.fill: parent
                    onClicked: { root.touch(); if (!mu.btOn) { root.setSetting("bt.on", true); bt.setOn(true) } else root.go("app:Settings#Bluetooth") } }
            }
        }

        // ── now playing ──
        Rectangle {
            id: card
            width: 858; height: cardCol.height + 44; radius: 18; border.width: 3; border.color: "black"; color: "white"
            Column {
                id: cardCol; x: 30; y: 22; width: 798; spacing: 6
                Caps { color: mu.ok && mu.pl.state === "error" ? root.accent : "#777"
                       text: !mu.ok ? "" : mu.pl.state === "playing" ? (mu.isMusic ? root.t("NOW PLAYING") : root.t("PLAYING RADIO"))
                             : mu.pl.state === "paused" ? root.t("PAUSED") : mu.pl.state === "loading" ? root.t("LOADING…")
                             : mu.pl.state === "error" ? root.t("COULDN'T PLAY") : root.t("READY") }
                Text { width: 798; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(52); font.weight: Font.DemiBold
                       text: mu.active && mu.pl.title ? mu.pl.title : mu.tracks.length ? root.t("Tap a song to play it") : root.t("No songs yet")
                       color: mu.active ? "black" : "#555" }
                Text { width: 798; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
                       text: mu.ok && mu.pl.state === "error" && mu.pl.error ? root.t(mu.pl.error) : mu.active ? (mu.pl.artist || "") : " " }
                // player errors (C++):
                // t: "Bluetooth audio isn't installed"
                // t: "Bluetooth is off"
                // t: "The player didn't start"
                // t: "Not a web address"
                // t: "The headphones' sound channel isn't ready yet. Wait a few seconds and press play again."
                // t: "Connect Bluetooth headphones or a speaker first"
                // t: "Audio isn't running: turn Bluetooth off and on"
                // t: "Couldn't start the sound on your headphones; try again"
                // t: "Couldn't reach that station"
                // progress: tap anywhere on the bar to jump there
                Item {
                    width: 798; height: 64
                    readonly property real frac: mu.active && mu.pl.duration > 0 ? Math.max(0, Math.min(1, mu.shownPos / mu.pl.duration)) : 0
                    Rectangle { y: 24; width: parent.width; height: 18; radius: 9; border.width: 2; border.color: "black"; color: "white" }
                    Rectangle { y: 24; width: Math.max(parent.frac > 0 ? 18 : 0, parent.width * parent.frac); height: 18; radius: 9; color: "black" }
                    MouseArea { anchors.fill: parent; enabled: mu.active && mu.pl.duration > 0
                        onClicked: (m) => { root.touch(); mu.pl.seek(Math.round(m.x / width * mu.pl.duration - mu.pl.position)) } }
                }
                Item {
                    width: 798; height: 30
                    Caps { color: "#555"; font.pixelSize: root.fs(20); text: mu.active ? mu.mmss(mu.shownPos) : "0:00" }
                    Caps { anchors.right: parent.right; color: "#555"; font.pixelSize: root.fs(20)
                           text: mu.active && mu.pl.duration <= 0 ? root.t("LIVE") : mu.active ? mu.mmss(mu.pl.duration) : "0:00" }
                }
                Item { width: 1; height: 8 }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
                    Btn { width: 190; height: 112; size: 44; label: "◀◀"; dim: !mu.isMusic; onClicked: if (mu.isMusic) mu.pl.prev() }
                    Btn { width: 250; height: 112; size: 48; filled: true; label: mu.playing || (mu.ok && mu.pl.state === "loading") ? "❚❚" : "▶"
                          onClicked: { if (mu.active) mu.pl.toggle(); else if (mu.tracks.length) mu.pl.playTrack(mu.ok && mu.pl.index >= 0 ? mu.pl.index : 0) } }
                    Btn { width: 190; height: 112; size: 44; label: "▶▶"; dim: !mu.isMusic; onClicked: if (mu.isMusic) mu.pl.next() }
                }
                Item { width: 1; height: 8 }
                Row {
                    spacing: 0
                    Btn { width: 96; height: 84; size: 40; label: "−"; onClicked: mu.pl.setVolume(Math.max(0, mu.pl.volume - 10)) }
                    Text { width: 130; height: 84; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
                           font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; text: mu.ok ? mu.pl.volume + "%" : "" }
                    Btn { width: 96; height: 84; size: 40; label: "+"; onClicked: mu.pl.setVolume(Math.min(100, mu.pl.volume + 10)) }
                    Item { width: 44; height: 1 }
                    Btn { width: 205; height: 84; size: 26; label: root.t("Shuffle"); filled: mu.ok && mu.pl.shuffle; onClicked: mu.pl.shuffle = !mu.pl.shuffle }
                    Item { width: 22; height: 1 }
                    Btn { width: 205; height: 84; size: 26; label: root.t("Repeat"); filled: mu.ok && mu.pl.repeat; onClicked: mu.pl.repeat = !mu.pl.repeat }
                }
            }
        }
    }

    // ── no songs: where they come from ──
    Column {
        visible: mu.ok && mu.tracks.length === 0; anchors.top: topCol.bottom; anchors.topMargin: 40; width: 858; spacing: 22
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; text: root.t("Where songs come from") }
        Btn { width: 858; height: 100; size: 30; filled: !mu.dl
              label: mu.dl ? root.t("Downloading %1 of %2…", Math.min(mu.dl.total, mu.dl.done + 1), mu.dl.total) : root.t("Get free songs")
              onClicked: if (!mu.dl) mu.pl.downloadSamples(MS.SAMPLES) }
        Rectangle {
            visible: !!mu.dl; width: 858; height: 18; radius: 9; border.width: 2; border.color: "black"
            Rectangle { height: 18; radius: 9; color: "black"; width: mu.dl && mu.dl.total ? Math.max(18, parent.width * mu.dl.done / mu.dl.total) : 0 }
        }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#444"; lineHeight: 1.15
               text: mu.dl ? (mu.dl.name ? root.t("Now: %1", mu.dl.name) : root.t("Starting…"))
                           : root.t("%1 songs, about %2 MB: classical piano, ragtime, jazz, blues, surf rock, electronic and ambient. Public domain and Creative Commons, free to keep and share (credits: docs/CREDITS.md).", MS.SAMPLES.length, MS.totalMB()) }
        Item { width: 1; height: 10 }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#444"; lineHeight: 1.15
               text: root.t("Or copy your own MP3s to %1 (over USB or SSH), then tap Rescan.", mu.ok ? mu.pl.musicFolder : "") }
        Btn { width: 260; height: 84; size: 28; label: root.t("Rescan"); onClicked: mu.pl.rescan() }
    }

    // ── the track list ──
    Item {
        visible: mu.ok && mu.tracks.length > 0
        anchors.top: topCol.bottom; anchors.topMargin: 14; anchors.bottom: nav.top; anchors.bottomMargin: 12; width: 858
        Item {
            id: listHead; width: 858; height: 56
            Caps { anchors.verticalCenter: parent.verticalCenter; color: "#777"; font.pixelSize: root.fs(18)
                   text: mu.dl ? root.t("DOWNLOADING %1 / %2…", Math.min(mu.dl.total, mu.dl.done + 1), mu.dl.total) : root.t("SONGS") }
            Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 180; height: 56; size: 22; label: root.t("Rescan")
                  onClicked: mu.pl.rescan() }
        }
        Column {
            anchors.top: listHead.bottom; anchors.topMargin: 4; width: 858
            Repeater {
                model: mu.rows
                Item {
                    width: 858; height: 72
                    readonly property int ti: mu.pageNo * mu.perPage + index
                    readonly property bool cur: mu.isMusic && mu.pl.index === ti
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Rectangle { visible: parent.cur; x: 0; y: 10; width: 8; height: parent.height - 20; color: "black" }
                    Text { x: 22; width: 44; anchors.verticalCenter: parent.verticalCenter; font.family: root.sans; font.pixelSize: root.fs(26)
                           color: parent.cur ? "black" : "#666"; text: parent.cur ? (mu.playing ? "▶" : "❚❚") : (parent.ti + 1) }
                    Column {
                        x: 76; width: 640; anchors.verticalCenter: parent.verticalCenter
                        Text { width: parent.width; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(30)
                               font.weight: parent.parent.cur ? Font.Bold : Font.Normal; text: modelData.title || modelData.file }
                        Text { width: parent.width; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(19); color: "#666"
                               text: modelData.artist || root.t("Unknown artist") }
                    }
                    Caps { anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; color: "#666"; font.pixelSize: root.fs(18)
                           text: mu.sizeMB(modelData.size) }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); mu.pl.playTrack(parent.ti) } }
                }
            }
        }
    }
    Row {
        id: nav; visible: mu.ok && mu.tracks.length > mu.perPage
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
        Btn { width: 260; height: 90; label: root.t("‹ Prev"); dim: mu.pageNo === 0; onClicked: mu.pageNo = Math.max(0, mu.pageNo - 1) }
        Caps { width: 200; height: 90; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(20)
               text: (mu.pageNo + 1) + " / " + mu.pages }
        Btn { width: 260; height: 90; label: root.t("Next ›"); dim: mu.pageNo >= mu.pages - 1; onClicked: mu.pageNo = Math.min(mu.pages - 1, mu.pageNo + 1) }
    }
}
