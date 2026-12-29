pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// niri state, kept up to date from `niri msg --json event-stream`.
// Actions are sent as JSON requests over $NIRI_SOCKET.
// Only runs inside a niri session (NIRI_SOCKET is set).
Singleton {
    id: root

    readonly property bool active: !!Quickshell.env("NIRI_SOCKET")

    property var workspaces: []
    property var windows: []
    property var layoutNames: []
    property int layoutIdx: 0
    property bool overviewOpen: false

    readonly property string currentLayout: layoutNames[layoutIdx] ?? ""
    readonly property string focusedOutput: workspaces.find(w => w.is_focused)?.output ?? ""

    function workspacesOn(output) {
        return workspaces.filter(w => w.output === output).sort((a, b) => a.idx - b.idx);
    }

    function activeWorkspaceOn(output) {
        return workspaces.find(w => w.output === output && w.is_active) ?? null;
    }

    // Windows of a workspace in on-screen order: tiled columns left to
    // right (top to bottom inside a column), then floating windows.
    function windowsOn(workspaceId) {
        return windows.filter(w => w.workspace_id === workspaceId).sort((a, b) => {
            if (a.is_floating !== b.is_floating)
                return a.is_floating ? 1 : -1;
            const pa = a.layout?.pos_in_scrolling_layout;
            const pb = b.layout?.pos_in_scrolling_layout;
            if (pa && pb)
                return (pa[0] - pb[0]) || (pa[1] - pb[1]);
            return a.id - b.id;
        });
    }

    // ── actions ───────────────────────────────────────────
    function action(name, args) {
        const req = {};
        req[name] = args ?? {};
        if (socket.connected) {
            socket.write(JSON.stringify({ Action: req }) + "\n");
            socket.flush();
        }
    }

    function focusWindow(id) { action("FocusWindow", { id: id }); }
    function closeWindow(id) { action("CloseWindow", { id: id }); }
    function focusWorkspace(id) { action("FocusWorkspace", { reference: { Id: id } }); }
    function switchLayoutNext() { action("SwitchLayout", { layout: "Next" }); }

    // ── event handling ───────────────────────────────────
    function patch(list, pred, changes) {
        return list.map(x => pred(x) ? Object.assign({}, x, changes(x)) : x);
    }

    function handle(line) {
        let ev;
        try {
            ev = JSON.parse(line);
        } catch (e) {
            return;
        }
        const key = Object.keys(ev)[0];
        const v = ev[key];

        switch (key) {
        case "WorkspacesChanged":
            workspaces = v.workspaces;
            break;
        case "WorkspaceActivated": {
            const target = workspaces.find(w => w.id === v.id);
            if (!target)
                break;
            workspaces = workspaces.map(w => {
                const n = Object.assign({}, w);
                if (w.output === target.output)
                    n.is_active = w.id === v.id;
                if (v.focused)
                    n.is_focused = w.id === v.id;
                return n;
            });
            break;
        }
        case "WorkspaceActiveWindowChanged":
            workspaces = patch(workspaces, w => w.id === v.workspace_id, () => ({ active_window_id: v.active_window_id }));
            break;
        case "WorkspaceUrgencyChanged":
            workspaces = patch(workspaces, w => w.id === v.id, () => ({ is_urgent: v.urgent }));
            break;
        case "WindowsChanged":
            windows = v.windows;
            break;
        case "WindowOpenedOrChanged": {
            const win = v.window;
            let list = windows.filter(w => w.id !== win.id);
            if (win.is_focused)
                list = patch(list, w => w.is_focused, () => ({ is_focused: false }));
            list.push(win);
            windows = list;
            break;
        }
        case "WindowClosed":
            windows = windows.filter(w => w.id !== v.id);
            break;
        case "WindowFocusChanged":
            windows = patch(windows, w => w.is_focused !== (w.id === v.id), w => ({ is_focused: w.id === v.id }));
            break;
        case "WindowUrgencyChanged":
            windows = patch(windows, w => w.id === v.id, () => ({ is_urgent: v.urgent }));
            break;
        case "WindowLayoutsChanged": {
            const changes = new Map(v.changes);
            windows = patch(windows, w => changes.has(w.id), w => ({ layout: changes.get(w.id) }));
            break;
        }
        case "KeyboardLayoutsChanged":
            layoutNames = v.keyboard_layouts.names;
            layoutIdx = v.keyboard_layouts.current_idx;
            break;
        case "KeyboardLayoutSwitched":
            layoutIdx = v.idx;
            break;
        case "OverviewOpenedOrClosed":
            overviewOpen = v.is_open;
            break;
        }
    }

    Process {
        id: events
        running: root.active
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: data => root.handle(data)
        }
        onExited: if (root.active) restart.start()
    }

    Socket {
        id: socket
        path: Quickshell.env("NIRI_SOCKET")
        connected: root.active
        parser: SplitParser {
            onRead: _ => {}
        }
        onConnectedChanged: if (!connected && root.active) restart.start()
    }

    Timer {
        id: restart
        interval: 1000
        onTriggered: {
            events.running = true;
            socket.connected = true;
        }
    }
}
