pragma Singleton
import QtQuick
import Quickshell

// Same palette as ../waybar/dark.css (Nord, the theme that wins there).
Singleton {
    readonly property color bg: "#2e3440"
    readonly property color bgHighlight: "#3b4252"
    readonly property color blue: "#88c0d0"
    readonly property color fg: "#d8dee9"
    readonly property color fgDark: "#a3acbd"
    readonly property color green: "#a3be8c"
    readonly property color orange: "#d08770"
    readonly property color red: "#bf616a"

    // Quick settings / notifications (GNOME-like popover)
    readonly property color accent: "#5e81ac"
    readonly property color accentFg: "#eceff4"
    readonly property color surface: "#3b4252"
    readonly property color surfaceHover: "#434c5e"
    readonly property color surfaceAlt: "#4c566a"
    readonly property string uiFont: "Adwaita Sans"

    readonly property string font: "JetBrainsMonoNL Nerd Font Propo"
    readonly property string monoFont: "JetBrainsMonoNL Nerd Font Mono"
    readonly property int fontSize: 12
    readonly property int barHeight: 28

    readonly property string home: Quickshell.env("HOME")

    function run(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd]);
    }
}
