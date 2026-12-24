import QtQuick
import Quickshell.Io
import qs
import qs.components

// GNOME-style privacy indicators: hidden while nothing is in use, a
// coloured pill per active device otherwise; the tooltip names the apps.
//   mic: green   camera: orange   screen sharing: red   location: blue
Module {
    id: root

    property var mic: []
    property var cam: []
    property var screen: []
    property bool loc: false

    readonly property var items: [
        { on: mic.length > 0, icon: "󰍬", color: "#30D158", label: "Microphone", apps: mic },
        { on: cam.length > 0, icon: "󰄀", color: "#FF9F0A", label: "Camera", apps: cam },
        { on: screen.length > 0, icon: "󰹑", color: "#FF453A", label: "Screen sharing", apps: screen },
        { on: loc, icon: "󰍎", color: "#0A84FF", label: "Location", apps: [] }
    ].filter(i => i.on)

    visible: items.length > 0
    padding: 6
    tooltipFormat: Text.StyledText
    tooltip: items.map(i => `<font color="${i.color}"><b>${i.icon}  ${i.label}</b></font>` + (i.apps.length ? "<br>&nbsp;&nbsp;&nbsp;&nbsp;" + i.apps.join("<br>&nbsp;&nbsp;&nbsp;&nbsp;") : " in use")).join("<br>")
    onClicked: Theme.run("flatpak run com.saivert.pwvucontrol")

    Repeater {
        model: root.items

        Rectangle {
            required property var modelData
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 18
            radius: 9
            color: modelData.color

            Text {
                anchors.centerIn: parent
                text: parent.modelData.icon
                color: Theme.bg
                font.family: Theme.font
                font.pixelSize: 13
            }
        }
    }

    Process {
        id: proc
        command: [Theme.home + "/.config/quickshell/scripts/privacy.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    root.mic = j.mic ?? [];
                    root.cam = j.cam ?? [];
                    root.screen = j.screen ?? [];
                    root.loc = j.loc ?? false;
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }
}
