import QtQuick
import qs.services
import qs.modules.niri as NiriBar
import qs.modules.mango as MangoBar
import qs.modules.somewm as SomeBar

// Workspaces (niri) or tags (Mango) of this output, whichever compositor
// is running. Implementations live in modules/<compositor>/Workspaces.qml.
Loader {
    id: root

    required property string output

    active: sourceComponent !== null
    sourceComponent: ({ niri: niri, mango: mango, somewm: somewm })[Compositor.name] ?? null

    Component {
        id: niri
        NiriBar.Workspaces { output: root.output }
    }

    Component {
        id: mango
        MangoBar.Workspaces { output: root.output }
    }

    Component {
        id: somewm
        SomeBar.Workspaces { output: root.output }
    }
}
