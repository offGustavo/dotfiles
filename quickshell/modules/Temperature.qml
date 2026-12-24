import QtQuick
import Quickshell.Io
import qs
import qs.components

Module {
    id: root

    property int celsius: 0

    text: " " + celsius + "°C"
    fg: celsius >= 80 ? Theme.red : Theme.fg
    onClicked: Theme.run("kitty -e btop")

    FileView {
        id: temp
        path: "/sys/class/thermal/thermal_zone0/temp"
        onLoaded: root.celsius = Math.round(Number(text().trim()) / 1000)
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: temp.reload()
    }
}
