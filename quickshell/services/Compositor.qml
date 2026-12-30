pragma Singleton
import QtQuick
import Quickshell

// The compositor quickshell runs under, and what the shared parts of the
// shell (popups, quick settings, keyboard layout) need from it. Bar
// modules that depend on the compositor have one implementation per
// compositor in modules/<name>/, picked by modules/Workspaces.qml and
// modules/Tasklist.qml.
Singleton {
    readonly property string name: Niri.active ? "niri" : Mango.active ? "mango" : SomeWM.active ? "somewm" : ""

    readonly property string focusedOutput: name === "niri" ? Niri.focusedOutput : name === "mango" ? Mango.focusedOutput : name === "somewm" ? SomeWM.focusedOutput : ""

    readonly property string currentLayout: name === "niri" ? Niri.currentLayout : name === "mango" ? Mango.keyboardLayout : name === "somewm" ? SomeWM.keyboardLayout : ""

    function switchLayoutNext() {
        if (name === "niri")
            Niri.switchLayoutNext();
        else if (name === "mango")
            Mango.switchLayoutNext();
        else if (name === "somewm")
            SomeWM.switchLayoutNext();
    }

    // shell commands for the quick settings' Log Out and Screenshot
    readonly property string quitCommand: name === "somewm" ? "somewm-client quit" : "niri msg action quit --skip-confirmation"
    readonly property string screenshotCommand: name === "somewm"
        ? 'f="$HOME/Pictures/Screenshots/somewm_screenshot_$(date "+%Y-%m-%d %H-%M-%S").png"; somewm-client screenshot interactive "$f" && wl-copy < "$f"'
        : "niri msg action screenshot"
}
