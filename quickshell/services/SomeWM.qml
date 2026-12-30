pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// somewm state, sent by ~/dotfiles/somewm/quickshell.lua as
// `EVENT qs_state {...}` lines on `somewm-client --subscribe` whenever it
// changes. Actions go through `somewm-client qs <command> [args]`.
// Only runs inside a somewm session (XDG_CURRENT_DESKTOP=somewm).
Singleton {
    id: root

    readonly property bool active: Quickshell.env("XDG_CURRENT_DESKTOP") === "somewm"

    // screens: name, is_focused, layout, tags [{index, name, is_active, is_urgent, client_count}]
    property var screens: []
    // clients, in on-screen order: id, title, appid, output, tags,
    // is_focused, is_floating, is_urgent, is_minimized, is_fullscreen
    property var clients: []
    property string keyboardLayout: ""

    readonly property string focusedOutput: screens.find(s => s.is_focused)?.name ?? ""

    // somewm's JSON encoder writes an empty array as {}
    function list(v) {
        return Array.isArray(v) ? v : [];
    }

    function screen(output) {
        return screens.find(s => s.name === output) ?? null;
    }

    function layoutOn(output) {
        return screen(output)?.layout ?? "";
    }

    function tagsOn(output) {
        return screen(output)?.tags ?? [];
    }

    // Windows on the shown tag(s) of an output, in on-screen order
    function clientsOn(output) {
        const shown = tagsOn(output).filter(t => t.is_active).map(t => t.index);
        return clients.filter(c => c.output === output && !c.is_minimized && c.tags.some(t => shown.includes(t)));
    }

    // ── actions ───────────────────────────────────────────
    function qs(args) {
        Quickshell.execDetached(["somewm-client", "qs"].concat(args.map(String)));
    }

    function focusClient(id) { qs(["focus", id]); }
    function closeClient(id) { qs(["close", id]); }
    function viewTag(output, index) { qs(["view", output, index]); }
    function viewPrev() { qs(["viewstep", -1]); }
    function viewNext() { qs(["viewstep", 1]); }
    function stepLayout(step) { qs(["layout", step]); }
    function switchLayoutNext() { qs(["kbnext"]); }
    function quit() { Quickshell.execDetached(["somewm-client", "quit"]); }

    // ── stream ────────────────────────────────────────────
    Process {
        id: events
        running: root.active
        command: ["somewm-client", "--subscribe"]
        stdout: SplitParser {
            onRead: line => {
                const prefix = "EVENT qs_state ";
                if (!line.startsWith(prefix))
                    return;
                try {
                    const d = JSON.parse(line.slice(prefix.length));
                    root.screens = root.list(d.screens).map(s => Object.assign(s, { tags: root.list(s.tags) }));
                    root.clients = root.list(d.clients).map(c => Object.assign(c, { tags: root.list(c.tags) }));
                    root.keyboardLayout = d.keyboard_layout ?? "";
                } catch (e) {}
            }
        }
        // Subscribed: ask for the current state (events only carry changes)
        onStarted: refresh.start()
        // somewm restarted or the stream broke: reconnect
        onExited: if (root.active) retry.start()
    }

    Timer {
        id: refresh
        interval: 200
        onTriggered: root.qs(["refresh"])
    }

    Timer {
        id: retry
        interval: 1000
        onTriggered: events.running = true
    }
}
