pragma Singleton
import QtQuick
import Quickshell

// The compositor quickshell runs under, and what the shared parts of the
// shell (popups, quick settings, keyboard layout) need from it. Bar
// modules that depend on the compositor have one implementation per
// compositor in modules/<name>/, picked by modules/Workspaces.qml and
// modules/Tasklist.qml.
Singleton {
    readonly property string name: Niri.active ? "niri" : Mango.active ? "mango" : ""

    readonly property string focusedOutput: name === "niri" ? Niri.focusedOutput : name === "mango" ? Mango.focusedOutput : ""

    readonly property string currentLayout: name === "niri" ? Niri.currentLayout : name === "mango" ? Mango.keyboardLayout : ""

    function switchLayoutNext() {
        if (name === "niri")
            Niri.switchLayoutNext();
        else if (name === "mango")
            Mango.switchLayoutNext();
    }
}
