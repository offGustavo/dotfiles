import QtQuick
import qs.services
import qs.modules.mango as MangoBar

// Window layout of this output, for compositors that have more than one
// (niri has only its scrolling layout, so nothing is shown there).
// Implementations live in modules/<compositor>/Layout.qml.
Loader {
    id: root

    required property string output

    active: sourceComponent !== null
    sourceComponent: ({ mango: mango })[Compositor.name] ?? null

    Component {
        id: mango
        MangoBar.Layout { output: root.output }
    }
}
