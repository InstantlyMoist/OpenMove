import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> The periodic table arranges all 118 known chemical elements by atomic number (the number of protons in the nucleus), from hydrogen (1) to oganesson (118). Elements in the same column (a <i>group</i>) behave alike; each row (a <i>period</i>) is one more shell of electrons."),
        "",
        root.t("<b>Reading the layout.</b>"),
        root.t("• 18 columns, numbered 1 to 18 left to right, and 7 rows. The two detached rows at the bottom are the lanthanides (57 to 71) and actinides (89 to 103), pulled out only so the table is not too wide."),
        root.t("• Metals are on the left and in the middle, nonmetals at the top right, and the metalloids (semi-metals) form a diagonal staircase between them."),
        root.t("• The far-right column holds the noble gases, which barely react. The far-left column holds the alkali metals, which react violently with water."),
        "",
        root.t("<b>Colours.</b> Each family has a light tint: alkali metals (pink), alkaline earth metals (sand), transition metals (blue), post-transition metals (green), metalloids (lilac), reactive nonmetals (yellow), noble gases (cyan), lanthanides (rose), actinides (orange) and elements whose properties are still unknown (grey)."),
        "",
        root.t("<b>How to use it.</b>"),
        root.t("• Tap any element to open its page: atomic number and mass, period and group, state at room temperature, who discovered it and when, and a fun fact."),
        root.t("• On a page use ‹ and › to step to the neighbouring element, and Table to go back."),
        root.t("• On the table, tap a colour in the key to highlight just that family; tap it again to clear. Random element jumps to a surprise."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Atomic mass is the average mass of an atom in atomic mass units; for elements with no stable form it is the mass number of the longest-lived isotope."),
        root.t("• Only two elements are liquid at room temperature: mercury and bromine."),
        root.t("• Quiz yourself: cover the names and try to find the symbols of H, C, N, O, Na, Fe, Au, Ag and Pb. Several come from Latin: Na (natrium), Fe (ferrum), Au (aurum), Ag (argentum), Pb (plumbum).")
    ].join("\n")
}
