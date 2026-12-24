import QtQuick
import Quickshell.Io
import qs
import qs.components
import qs.services

// Network status (click: quick settings). No hover info: it is part of the
// status group in Bar.qml.
Module {
    id: root

    property string output: ""
    property string type: "disconnected" // wifi | ethernet | disconnected
    property string iface: ""
    property string essid: ""
    property int signal: 0
    property string ip: ""

    text: type === "wifi" ? " " + essid : type === "ethernet" ? "󰈀" : "󱐅"
    fg: type === "disconnected" ? Theme.red : Theme.fg
    onClicked: Panel.toggle(root.output, root.centerX())

    // Prints: type|iface|essid|signal|ip
    Process {
        id: status
        command: ["sh", "-c", `
            line=$(nmcli -t -f DEVICE,TYPE,STATE device status 2>/dev/null | awk -F: '$3=="connected" && ($2=="wifi" || $2=="ethernet") {print; exit}')
            dev=\${line%%:*}; rest=\${line#*:}; type=\${rest%%:*}
            [ -z "$dev" ] && { echo "disconnected||||"; exit; }
            essid=""; sig=0
            if [ "$type" = wifi ]; then
              w=$(nmcli -t -f ACTIVE,SIGNAL,SSID device wifi list ifname "$dev" --rescan no 2>/dev/null | awk -F: '$1=="yes" {print; exit}')
              sig=$(echo "$w" | cut -d: -f2); essid=$(echo "$w" | cut -d: -f3-)
            fi
            ip=$(ip -4 -o addr show dev "$dev" 2>/dev/null | awk '{print $4; exit}')
            echo "$type|$dev|$essid|$sig|$ip"
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("|");
                if (f.length < 5)
                    return;
                root.type = f[0];
                root.iface = f[1];
                root.essid = f[2];
                root.signal = parseInt(f[3]) || 0;
                root.ip = f[4];
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: status.running = true
    }
}
