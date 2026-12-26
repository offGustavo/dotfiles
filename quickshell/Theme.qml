pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Tokyonight (Night when dark, Day when light), following the GNOME
// color-scheme setting that toggle-dark-mode.sh flips via dconf.
//
// Previous palette, Nord (same as ../waybar/dark.css, the theme that wins there):
//     bg:           "#2e3440"
//     bgHighlight:  "#3b4252"
//     blue:         "#88c0d0"
//     fg:           "#d8dee9"
//     fgDark:       "#a3acbd"
//     green:        "#a3be8c"
//     orange:       "#d08770"
//     red:          "#bf616a"
//     accent:       "#5e81ac"
//     accentFg:     "#eceff4"
//     surface:      "#3b4252"
//     surfaceHover: "#434c5e"
//     surfaceAlt:   "#4c566a"
Singleton {
    id: root

    property bool dark: true

    readonly property var night: ({
        bg: "#1a1b26",
        bgHighlight: "#292e42",
        blue: "#7aa2f7",
        fg: "#c0caf5",
        fgDark: "#a9b1d6",
        green: "#9ece6a",
        orange: "#ff9e64",
        red: "#f7768e",
        accent: "#3d59a1",
        accentFg: "#c0caf5",
        surface: "#24283b",
        surfaceHover: "#292e42",
        surfaceAlt: "#414868"
    })

    readonly property var day: ({
        bg: "#e1e2e7",
        bgHighlight: "#c4c8da",
        blue: "#2e7de9",
        fg: "#3760bf",
        fgDark: "#6172b0",
        green: "#587539",
        orange: "#b15c00",
        red: "#f52a65",
        accent: "#2e7de9",
        accentFg: "#ffffff",
        surface: "#d0d5e3",
        surfaceHover: "#c4c8da",
        surfaceAlt: "#a8aecb"
    })

    readonly property var palette: dark ? night : day

    readonly property color bg: palette.bg
    readonly property color bgHighlight: palette.bgHighlight
    readonly property color blue: palette.blue
    readonly property color fg: palette.fg
    readonly property color fgDark: palette.fgDark
    readonly property color green: palette.green
    readonly property color orange: palette.orange
    readonly property color red: palette.red

    // Quick settings / notifications (GNOME-like popover)
    readonly property color accent: palette.accent
    readonly property color accentFg: palette.accentFg
    readonly property color surface: palette.surface
    readonly property color surfaceHover: palette.surfaceHover
    readonly property color surfaceAlt: palette.surfaceAlt
    // Base for translucent hover/border overlays: light on dark, dark on light.
    readonly property color overlay: dark ? "#ffffff" : "#000000"
    readonly property string uiFont: "Adwaita Sans"

    readonly property string font: "JetBrainsMonoNL Nerd Font Propo"
    readonly property string monoFont: "JetBrainsMonoNL Nerd Font Mono"
    readonly property int fontSize: 12
    readonly property int barHeight: 28

    readonly property string home: Quickshell.env("HOME")

    function run(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function applyScheme(value) {
        if (value.includes("prefer-dark"))
            root.dark = true;
        else if (value.includes("prefer-light") || value.includes("default"))
            root.dark = false;
    }

    // Initial value, then live updates.
    Process {
        running: true
        command: ["dconf", "read", "/org/gnome/desktop/interface/color-scheme"]
        stdout: StdioCollector {
            onStreamFinished: root.applyScheme(text)
        }
    }

    Process {
        id: watcher
        running: true
        command: ["dconf", "watch", "/org/gnome/desktop/interface/color-scheme"]
        stdout: SplitParser {
            onRead: line => root.applyScheme(line)
        }
        // Restart the watcher if it ever exits.
        onRunningChanged: if (!running) restartWatcher.start()
    }

    Timer {
        id: restartWatcher
        interval: 2000
        onTriggered: watcher.running = true
    }
}
