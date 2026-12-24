import QtQuick
import Quickshell.Io
import qs
import qs.components

Module {
    id: root

    property real totalKb: 0
    property real usedKb: 0

    text: "󰍛 " + (totalKb > 0 ? Math.round(100 * usedKb / totalKb) : 0) + "%"
    tooltip: (usedKb / 1048576).toFixed(1) + " GiB / " + (totalKb / 1048576).toFixed(1) + " GiB"
    onClicked: Theme.run("kitty -e btop")

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const get = k => Number((text().match(new RegExp("^" + k + ":\\s+(\\d+)", "m")) ?? [0, 0])[1]);
            root.totalKb = get("MemTotal");
            root.usedKb = root.totalKb - get("MemAvailable");
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: meminfo.reload()
    }
}
