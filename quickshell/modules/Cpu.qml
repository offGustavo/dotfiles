import QtQuick
import Quickshell.Io
import qs
import qs.components

Module {
    id: root

    property int usage: 0
    property var last: null

    text: " " + usage + "%"
    onClicked: Theme.run("kitty -e btop")

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = f[3] + f[4];
            const total = f.reduce((a, b) => a + b, 0);
            if (root.last) {
                const dt = total - root.last.total;
                root.usage = dt > 0 ? Math.round(100 * (1 - (idle - root.last.idle) / dt)) : 0;
            }
            root.last = { idle: idle, total: total };
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: stat.reload()
    }
}
