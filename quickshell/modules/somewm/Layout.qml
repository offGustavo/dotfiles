import QtQuick
import qs.components
import qs.services

// somewm layout of this output's current tag (carousel, tile, max, ...).
//   left click: next layout   scroll: step through the layouts
Module {
    id: root

    required property string output

    readonly property string layout: SomeWM.layoutOn(output)

    visible: layout !== ""
    text: "󰕰 " + layout
    tooltip: "Layout: " + layout + "\nclick: next layout\nscroll: all layouts"
    onClicked: SomeWM.stepLayout(1)
    onScrolled: steps => SomeWM.stepLayout(-steps)
}
