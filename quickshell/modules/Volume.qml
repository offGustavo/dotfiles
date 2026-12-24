import QtQuick
import Quickshell.Services.Pipewire
import qs
import qs.components
import qs.services

// left click: mute   right click: quick settings   middle click: pwvucontrol
// scroll: volume
Module {
    id: root

    property string output: ""

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int volume: Math.round((sink?.audio?.volume ?? 0) * 100)
    readonly property var icons: ["", "", ""]

    visible: sink !== null
    fg: muted ? Theme.red : Theme.fg
    tooltip: (sink?.description ?? "") + "\n" + volume + "%" + "\n\nClick: mute · Right click: quick settings · Scroll: volume"

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.muted ? "󰝟" : root.icons[Math.min(2, Math.floor(root.volume / 34))]
        color: root.fg
        font.family: Theme.font
        font.pixelSize: root.fontSize
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.muted ? "Muted" : root.volume + "%"
        color: root.fg
        font.family: Theme.font
        font.pixelSize: root.fontSize
    }

    onScrolled: s => {
        if (!sink?.audio)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, Math.round(sink.audio.volume * 100 + s * 5) / 100));
    }

    onClicked: m => {
        if (m.button === Qt.LeftButton) {
            if (sink?.audio)
                sink.audio.muted = !sink.audio.muted;
        } else if (m.button === Qt.MiddleButton) {
            Theme.run("flatpak run com.saivert.pwvucontrol");
        } else {
            Panel.toggle(root.output, root.centerX());
        }
    }

    PwObjectTracker {
        objects: [root.sink]
    }
}
