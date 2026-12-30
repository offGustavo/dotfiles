import QtQuick
import qs.services
import qs.modules.niri as NiriBar
import qs.modules.mango as MangoBar
import qs.modules.somewm as SomeBar

// Window list of this output for the running compositor; fills whatever
// space the bar gives it. Implementations live in
// modules/<compositor>/Tasklist.qml.
Loader {
    id: root

    required property string output

    active: sourceComponent !== null
    sourceComponent: ({ niri: niri, mango: mango, somewm: somewm })[Compositor.name] ?? null

    Component {
        id: niri
        NiriBar.Tasklist { output: root.output }
    }

    Component {
        id: mango
        MangoBar.Tasklist { output: root.output }
    }

    Component {
        id: somewm
        SomeBar.Tasklist { output: root.output }
    }
}
