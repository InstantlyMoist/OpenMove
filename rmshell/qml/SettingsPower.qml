import QtQuick
// Settings › Power & sleep
Column {
    id: sp
    width: 858; spacing: 24
    property bool wifi: sys.wifiEnabled()
    Connections { target: sys; function onWifiChanged() { sp.wifi = sys.wifiEnabled() } }
    property bool fast: sys.cpuFast()
    SetChoice { label: "AUTO-SLEEP WHEN NOT TOUCHED FOR"; path: "power.autoSleep"; dflt: 15
                options: [[0, "Never"], [5, "5 min"], [15, "15 min"], [30, "30 min"], [60, "1 hour"]]
                note: "Timers, the desk clock, Doom, the notes editor and AI answers keep it awake." }
    SetToggle { label: "SLEEP WHEN THE COVER CLOSES"; path: "power.coverSleep"; dflt: true
                note: "Folio cover. Closing it puts the tablet to sleep." }
    SetToggle { label: "WAKE WHEN THE COVER OPENS"; path: "power.coverWake"; dflt: true
                note: "Otherwise only the power button wakes it." }
    SetToggle { label: "STAY ON WHEN PLUGGED IN AND OPEN"; path: "power.awakeCharging"; dflt: false
                note: "No auto-sleep while charging with the cover open. Closing the cover or pressing power still sleeps it." }
    SetToggle { label: "FAST CPU"; on: sp.fast
                note: "Locks the CPU at full speed. A bit snappier, uses more battery while awake."
                onToggled: function (v) { sys.setCpuFast(v); sp.fast = sys.cpuFast() } }
    SetToggle { label: "FAST SCREEN UPDATES (EXPERIMENTAL)"; path: "display.fastRefresh"; dflt: false
                note: "Uses the quickest e-ink waveform while you scroll, turn pages or type, then redraws the screen cleanly about a second after you stop (one flash). Less flicker per tap, some grey smearing until then." }
    SetToggle { label: "WI-FI"; on: sp.wifi
                note: "News, weather and downloads need it. Off saves a little battery."
                onToggled: function (v) { sys.setWifi(v); sp.wifi = sys.wifiEnabled() } }
    Row { spacing: 10
        Btn { width: 424; height: 80; size: 26; label: "Log in to Wi-Fi"; filled: browser.portal; onClicked: { browser.checkPortal(true); root.openBrowser("portal") } }
        Serif { width: 424; height: 80; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(22); color: "#555"
                text: browser.portal ? "This Wi-Fi needs a login." : "For hotel, train or café Wi-Fi with a sign-in page." } }
    Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#555"
            text: "After you press power the tablet waits up to 30 seconds before it really sleeps: the screen's power chip needs that after each refresh. Swipe down from the top-right corner anywhere for quick settings." }
}
