import QtQuick
import qs.components
import qs.services

// Mango layout of this output's current tag (tile, scroller, monocle, ...).
//   left click: next layout of circle_layout (like Mod+Shift+Space)
//   scroll: step through every layout
Module {
    id: root

    required property string output

    readonly property var layout: Mango.layoutOn(output)

    visible: layout.symbol !== ""
    text: "󰕰 " + layout.name
    tooltip: "Layout: " + layout.name + " [" + layout.symbol + "]\nclick: next layout\nscroll: all layouts"
    onClicked: Mango.cycleLayout()
    onScrolled: steps => Mango.stepLayout(output, -steps)
}
