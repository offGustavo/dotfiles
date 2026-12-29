pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Mango state, kept up to date from `mmsg watch ...` (one JSON object per
// line). Actions go through `mmsg dispatch <func>[,args] [client,<id>]`.
// Only runs inside a Mango session (MANGO_INSTANCE_SIGNATURE is set).
Singleton {
    id: root

    readonly property bool active: !!Quickshell.env("MANGO_INSTANCE_SIGNATURE")

    // monitors: name, active, tags [{index, is_active, is_urgent, client_count}],
    // active_tags, keyboardlayout, ...
    property var monitors: []
    // clients: id, title, appid, monitor, tags, is_focused, is_floating, x, ...
    property var clients: []
    property string keyboardLayout: ""
    // every layout mango has: [{symbol, name}], from `mmsg get layouts`
    property var layouts: []

    readonly property string focusedOutput: monitors.find(m => m.active)?.name ?? ""

    function monitor(output) {
        return monitors.find(m => m.name === output) ?? null;
    }

    // layout of the output's current tag: {symbol, name}
    function layoutOn(output) {
        const symbol = monitor(output)?.layout_symbol ?? "";
        return layouts.find(l => l.symbol === symbol) ?? { symbol: symbol, name: symbol };
    }

    function tagsOn(output) {
        return monitor(output)?.tags ?? [];
    }

    // Clients visible on the active tag(s) of an output, in on-screen
    // order: tiled left to right (top to bottom), then floating ones.
    function clientsOn(output) {
        const tags = monitor(output)?.active_tags ?? [];
        return clients.filter(c => c.monitor === output && !c.is_minimized && !c.is_scratchpad && c.tags.some(t => tags.includes(t))).sort((a, b) => {
            if (a.is_floating !== b.is_floating)
                return a.is_floating ? 1 : -1;
            return (a.x - b.x) || (a.y - b.y) || (a.id - b.id);
        });
    }

    // ── actions ───────────────────────────────────────────
    function dispatch(func, args, clientId) {
        const cmd = ["mmsg", "dispatch", [func].concat(args ?? []).join(",")];
        if (clientId !== undefined)
            cmd.push("client," + clientId);
        Quickshell.execDetached(cmd);
    }

    function focusClient(id) { dispatch("focusid", [], id); }
    function closeClient(id) { dispatch("killclient", [], id); }
    function viewTag(output, index) { dispatch("viewcrossmon", [index, output]); }
    function viewPrev() { dispatch("viewtoleft_have_client"); }
    function viewNext() { dispatch("viewtoright_have_client"); }
    function switchLayoutNext() { dispatch("switch_keyboard_layout"); }
    // next layout of circle_layout (config.conf), like Mod+Shift+Space
    function cycleLayout() { dispatch("switch_layout"); }
    function setLayout(name) { dispatch("setlayout", [name]); }
    // step through all of mango's layouts, from the output's current one
    function stepLayout(output, step) {
        if (layouts.length === 0)
            return;
        const i = layouts.findIndex(l => l.name === layoutOn(output).name);
        setLayout(layouts[(i + step + layouts.length) % layouts.length].name);
    }

    // ── streams ───────────────────────────────────────────
    component Watch: Process {
        id: proc
        required property string what
        signal message(var data)

        running: root.active
        command: ["mmsg", "watch", what]
        stdout: SplitParser {
            onRead: line => {
                try {
                    proc.message(JSON.parse(line));
                } catch (e) {}
            }
        }
        // mango restarted or the stream broke: reconnect
        onExited: if (root.active) retry.start()

        property Timer retry: Timer {
            interval: 1000
            onTriggered: proc.running = true
        }
    }

    Watch {
        what: "all-monitors"
        onMessage: d => root.monitors = d.monitors ?? []
    }

    Watch {
        what: "all-clients"
        onMessage: d => root.clients = d.clients ?? []
    }

    Process {
        running: root.active
        command: ["mmsg", "get", "layouts"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.layouts = JSON.parse(text).layouts ?? [];
                } catch (e) {}
            }
        }
    }

    Watch {
        what: "keyboardlayout"
        onMessage: d => root.keyboardLayout = d.layout ?? ""
    }
}
