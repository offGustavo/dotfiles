import QtQuick
import Quickshell.Io
import qs
import qs.components

// Hidden when there is no backlight device (desktop).
Module {
    id: root

    property int percent: -1
    readonly property var icons: ["󰃞", "󰃟", "󰃠"]

    visible: percent >= 0
    text: icons[Math.min(2, Math.floor(percent / 34))] + " " + percent + "%"
    onScrolled: s => {
        Theme.run(`brightnessctl set 5%${s > 0 ? "+" : "-"}`);
        refresh.restart();
    }
    onClicked: Theme.run("~/.config/hypr/scripts/toggle-dark-mode.sh")

    Process {
        id: proc
        // brightnessctl -m: name,class,current,percent,max
        command: ["sh", "-c", "ls /sys/class/backlight/* >/dev/null 2>&1 && brightnessctl -m -c backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",");
                root.percent = f.length >= 4 ? parseInt(f[3]) : -1;
            }
        }
    }

    Timer {
        id: refresh
        interval: 100
        onTriggered: proc.running = true
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }
}
