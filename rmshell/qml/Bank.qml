import QtQuick
// The shared casino chip balance, saved in data/casino.json
QtObject {
    property int chips: 1000
    function load() { try { var o = JSON.parse(sys.readData("casino") || "{}"); if (o.chips !== undefined) chips = o.chips } catch (e) {} }
    function save() { sys.writeData("casino", JSON.stringify({ chips: chips })) }
    function add(n) { chips += n; save() }
    Component.onCompleted: load()
}
