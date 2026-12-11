import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A guide to 60 prehistoric animals: dinosaurs, plus a few relatives that are not dinosaurs, such as flying pterosaurs and marine reptiles."),
        "",
        root.t("<b>Browse.</b> The list is sorted longest first. Use the filters at the top to show one period (Triassic, Jurassic, Cretaceous) or only the not-dinosaurs. Eight animals appear per page."),
        "",
        root.t("<b>Details.</b> Tap an animal to see when it lived, what it ate, its length, where its fossils were found and a fun fact. The bars compare its length with an average adult human (1.7 m). Use ‹ Prev and Next › to move through the list."),
        "",
        root.t("<b>Quiz.</b> Ten questions: when an animal lived, what it ate, or which of two animals was longer. Tap an answer, then Next. Your best score is saved."),
        "",
        root.t("<b>Periods.</b> Triassic is about 252 to 201 million years ago, Jurassic 201 to 145 million, and Cretaceous 145 to 66 million years ago. Dinosaurs died out at the end of the Cretaceous, apart from birds."),
        "",
        root.t("<b>Tip.</b> Many lengths are estimates that change as new fossils are found. Treat the numbers as rough guides.")
    ].join("\n")
}
