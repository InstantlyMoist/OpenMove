import QtQuick
// Settings › Phone page: a small web page on the Wi-Fi address, PIN protected, off by default.
Column {
    id: sw
    width: 858; spacing: 24
    SetToggle { label: root.t("PHONE PAGE"); path: "web.enabled"; dflt: false
                note: root.t("Add news feeds, shopping items, a journal note, a book, pictures for the sleep screen or fonts from a phone on the same Wi-Fi. Switches itself off after 15 minutes without use.") }
    Caps { width: 858; wrapMode: Text.WordWrap; color: "#777"; font.pixelSize: root.fs(18)
           text: sys.wifiName ? root.t("TABLET IS ON WI-FI: %1 · YOUR PHONE NEEDS THE SAME ONE", sys.wifiName.toUpperCase())
                 : /^Wi-Fi \d/.test(sys.network) ? root.t("TABLET IS ON WI-FI · YOUR PHONE NEEDS THE SAME ONE") : root.t("TABLET IS NOT ON WI-FI") }
    Serif { visible: web.running; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; text: web.url }
    Serif { visible: web.running; width: 858; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; text: root.t("PIN  %1", web.pin) }
    Serif { visible: !web.running && web.message !== ""; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#a00"; text: root.t(web.message) }
    // messages from web.cpp:
    // t: "No Wi-Fi connection."
    // t: "Could not listen on port %1."
    // t: "Switched off after 15 minutes without use."
    // t: "Wi-Fi connection lost."
    // t: "Wi-Fi address changed. Switch it on again."
    Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#555"
            text: root.t("Open the address in the phone's browser (type it exactly, with http://) and type the PIN. If the browser warns that the page isn't secure, choose to continue: it's plain http on your own Wi-Fi. A new PIN is made every time you switch it on. Anyone on your Wi-Fi who has the PIN can use the page, so switch it off when you are done.") }
}
