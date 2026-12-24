pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which tray icons are pinned to the bar (Windows-style tray); the rest
// live in the overflow flyout. Saved in the shell's state dir.
Singleton {
    id: root

    readonly property alias pinned: adapter.pinned
    // a tray icon is being dragged (enlarges the drop zones)
    property bool dragging: false

    readonly property string mime: "application/x-qs-tray"

    function isPinned(id) {
        return pinned.includes(id);
    }

    // pin `id` at `index` (moves it if already pinned)
    function pin(id, index) {
        const list = pinned.filter(p => p !== id);
        const old = pinned.indexOf(id);
        if (old >= 0 && old < index)
            index--;
        list.splice(Math.max(0, Math.min(index, list.length)), 0, id);
        adapter.pinned = list;
    }

    function unpin(id) {
        adapter.pinned = pinned.filter(p => p !== id);
    }

    FileView {
        id: file
        path: Quickshell.statePath("tray.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: adapter
            property list<string> pinned: []
        }
    }

    Process {
        running: true
        command: ["mkdir", "-p", Quickshell.stateDir]
    }
}
