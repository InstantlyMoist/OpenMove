import QtQuick
Item {
    anchors.fill: parent
    FontLoader { id: ft; source: "fonts/Silkscreen-Regular.ttf" }
    FontLoader { id: px; source: "fonts/PixelifySans.ttf" }
    property int pg: 0
    readonly property var kinds: ["app", "smile", "star", "disk", "doc", "grid", "pad", "clock"]
    function kindFor(label) { var s = 0; for (var i = 0; i < label.length; i++) s += label.charCodeAt(i); return kinds[s % kinds.length] }
    // flat list of rows: {head: name} or {items: [[label,page] x4]}; then greedy pages by height
    readonly property var pages: {
        var tab = root.appTabs[root.appsTab], secs = tab ? tab[1] : [], pgs = [], cur = [], h = 0, budget = 1280
        function push(r, rh) { if (h + rh > budget && cur.length) { pgs.push(cur); cur = []; h = 0 } cur.push(r); h += rh }
        for (var i = 0; i < secs.length; i++) {
            var its = secs[i][1].filter(function (a) { return !root.appHidden(a[1]) })
            if (!its.length) continue
            if (h + 70 + 150 > budget && cur.length) { pgs.push(cur); cur = []; h = 0 }
            push({ head: secs[i][0] }, 70)
            for (var j = 0; j < its.length; j += 4) {
                push({ items: its.slice(j, j + 4) }, 150)
                // keep a section header with at least its first row
            }
        }
        if (cur.length) pgs.push(cur)
        return pgs
    }
    readonly property int pageCount: Math.max(1, pages.length)
    Connections { target: root; function onAppsTabChanged() { pg = 0 } }

    Image { anchors.fill: parent; source: "dither.png"; fillMode: Image.Tile; smooth: false }

    Rectangle { x: 0; y: 0; width: 954; height: 58; color: "white"
        Rectangle { y: 56; width: parent.width; height: 2; color: "black" }
        PixIcon { kind: "logo"; px: 3; x: 28; y: 5 }
        Row { x: 96; height: 56; spacing: 8
            Repeater { model: [root.t("Desk"), root.t("Files"), root.t("View"), root.t("Extras")]
                Item { width: lbl.width + 22; height: 56
                    Text { id: lbl; anchors.centerIn: parent; text: modelData; font.family: ft.name; font.pixelSize: root.fs(21); font.underline: index === 0 }
                    MouseArea { enabled: index === 0; anchors.fill: parent; onClicked: root.go("home") } } } }
        Text { anchors.right: parent.right; anchors.rightMargin: 30; anchors.verticalCenter: parent.verticalCenter
               text: root.clock(root.now); font.family: ft.name; font.pixelSize: root.fs(26) }
    }

    Win { id: win; x: 40; y: 94; width: 874; height: 1520
        title: (root.appTabs[root.appsTab] ? root.t(root.appTabs[root.appsTab][0]) : "").toUpperCase() + "  " + (pg + 1) + "/" + pageCount
        onClosed: root.go("home")
        // view-by tab row
        Row { id: tabRow; x: 0; y: 0
            Repeater { model: root.appTabs
                Rectangle { width: win.bodyItem.width / root.appTabs.length; height: 72
                    color: root.appsTab === index ? "black" : "white"
                    Rectangle { y: parent.height - 2; width: parent.width; height: 2; color: "black" }
                    Rectangle { visible: index > 0; width: 2; height: parent.height; color: "black" }
                    Text { anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                           text: root.t(modelData[0]); font.family: ft.name; font.pixelSize: root.fs(20); color: root.appsTab === index ? "white" : "black" }
                    MouseArea { anchors.fill: parent; onClicked: root.appsTab = index }
                }
            }
        }
        Column { x: 20; y: 90; width: win.bodyItem.width - 40
            Repeater { model: pages[Math.min(pg, pages.length - 1)] || []
                Loader { width: parent.width
                    sourceComponent: modelData.head !== undefined ? headC : rowC
                    property var d: modelData
                }
            }
        }
        // pager
        Item { x: 0; y: win.bodyItem.height - 92; width: win.bodyItem.width; height: 92
            Rectangle { width: parent.width; height: 2; color: "black" }
            Repeater { model: [{ t: root.t("< PREV"), e: pg > 0 }, { t: root.t("NEXT >"), e: pg < pageCount - 1 }]
                Rectangle { x: index === 0 ? 20 : parent.width - 20 - width; y: 14; width: 200; height: 64
                    color: modelData.e ? "black" : "white"; border.width: 3; border.color: "black"
                    Text { anchors.centerIn: parent; text: modelData.t; font.family: ft.name; font.pixelSize: root.fs(24); color: modelData.e ? "white" : "black"; opacity: 1 }
                    Rectangle { visible: !modelData.e; anchors.fill: parent; anchors.margins: 3; color: "white"
                        Text { anchors.centerIn: parent; text: modelData.t; font.family: ft.name; font.pixelSize: root.fs(24); color: "black" } }
                    MouseArea { anchors.fill: parent; enabled: modelData.e; onClicked: pg += index === 0 ? -1 : 1 }
                }
            }
            Rectangle { anchors.centerIn: parent; width: 200; height: 64; color: "white"; border.width: 3
                Text { anchors.centerIn: parent; text: root.t("HOME"); font.family: ft.name; font.pixelSize: root.fs(24) }
                MouseArea { anchors.fill: parent; onClicked: root.go("home") } }
        }
    }

    Component { id: headC
        Item { height: 70; width: 834
            PixIcon { kind: "folder"; px: 3; y: 10 }
            Text { x: 62; anchors.verticalCenter: parent.verticalCenter; text: root.t(d.head).toUpperCase(); font.family: ft.name; font.pixelSize: root.fs(24) }
            Rectangle { x: 62 + 0; y: parent.height - 6; width: parent.width - 62; height: 2; color: "black" }
        }
    }
    Component { id: rowC
        Row { height: 150; width: 834
            Repeater { model: d.items
                Item { width: 834 / 4; height: 150
                    PixIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 6; kind: modelData[1] === "sleep" ? "trash" : kindFor(modelData[0]); px: 4 }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 80; width: parent.width - 10; height: 38; color: "white"; border.width: 2
                        Text { id: lb; anchors.centerIn: parent; width: parent.width - 14; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18
                               text: root.t(modelData[0]); font.family: px.name; font.pixelSize: root.fs(22) } }
                    MouseArea { anchors.fill: parent; onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) }
                }
            }
        }
    }
}
