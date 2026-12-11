import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A cellular automaton is a row of cells, each either black or white. Each new row is built from the one above it, using one rule that looks at every cell and its two neighbours. Stacking the rows down the screen shows how the rule behaves over time."),
        "",
        root.t("<b>The rule number.</b> Every rule is a number from 0 to 255. There are eight possible three-cell patterns (for example black-white-black), and the rule says whether the middle cell is black or white in the next row. Rule 30 means 00011110 in binary, and the rule bits are read from pattern 111 down to 000."),
        "",
        root.t("<b>Controls.</b>"),
        root.t("• - 1 and + 1 step through all 256 rules."),
        root.t("• Random picks a rule at random."),
        root.t("• The Rule 30, 90, 110 and 184 buttons jump straight to famous examples."),
        root.t("• 1 cell starts from a single black cell. Random starts from a random row instead."),
        root.t("• Next page continues the pattern below the current page, so you can watch it grow."),
        "",
        root.t("<b>Famous rules.</b>"),
        root.t("• <b>Rule 30</b> looks chaotic and random, yet is fully deterministic. It has been used as a random number source."),
        root.t("• <b>Rule 90</b> grows a Sierpinski triangle, a fractal made of nested triangles."),
        root.t("• <b>Rule 110</b> produces complex, moving structures and can perform any computation."),
        root.t("• <b>Rule 184</b> models traffic: cars jam up in clumps and move at a steady average speed."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Rule 0 erases everything in one row. Rule 204 copies the row unchanged."),
        root.t("• Many rules settle into stripes or blocks. Use Next page on a few rules to see which ones keep changing."),
        root.t("• Compare rules 30 and 90 starting from the same single cell to see how small changes in the rule change the whole picture.")
    ].join("\n")
}
