import QtQuick
import Quickshell.Io
import qs
import qs.components

// Reuses the waybar script (wttr.in).
Module {
    id: root

    visible: text !== ""
    tooltipMono: true
    onClicked: Theme.run("xdg-open https://wttr.in/Guaratingueta")

    Process {
        id: proc
        command: ["sh", "-c", Theme.home + "/.config/waybar/scripts/weather.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    root.text = j.text;
                    root.tooltip = j.tooltip.replace(/^<tt>|<\/tt>$/g, "");
                } catch (e) {}
            }
        }
    }

    Timer {
        // retry soon if the first fetch failed (no network yet)
        interval: root.text === "" ? 60000 : 3600000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }
}
