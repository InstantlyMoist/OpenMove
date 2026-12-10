import QtQuick
// Settings › Phone page: a small web page on the Wi-Fi address, PIN protected, off by default.
Column {
    id: sw
    width: 858; spacing: 24
    SetToggle { label: "PHONE PAGE"; path: "web.enabled"; dflt: false
                note: "Add news feeds, shopping items, a journal note, a book or pictures for the sleep screen from a phone on the same Wi-Fi. Switches itself off after 15 minutes without use." }
    Serif { visible: web.running; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; text: web.url }
    Serif { visible: web.running; width: 858; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; text: "PIN  " + web.pin }
    Serif { visible: !web.running && web.message !== ""; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#a00"; text: web.message }
    Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#555"
            text: "Open the address in the phone's browser and type the PIN. A new PIN is made every time you switch it on. Anyone on your Wi-Fi who has the PIN can use the page, so switch it off when you are done." }
}
