pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// State of the quick settings popover (GNOME-style), plus the bits of
// system state it shows that have no Quickshell service: night light,
// dark style, airplane mode and backlight.
Singleton {
    id: root

    property bool open: false
    property string screen: ""
    // GNOME "collapsible" design: only one of the two groups (quick
    // settings / notifications) is expanded at a time.
    property bool notifsExpanded: false
    // "", "audio", "wifi", "bluetooth", "power" (mode) or "session"
    property string submenu: ""
    // x (screen coords) of the bar icon that opened the popover, so it
    // opens centred under it like GNOME's menus; -1 = right edge (ipc)
    property real anchorX: -1

    property bool nightLight: false
    property bool darkStyle: false
    property bool airplane: false
    property bool hasBacklight: false
    property real brightness: 0

    function target(output) {
        return output || Compositor.focusedOutput || (Quickshell.screens[0]?.name ?? "");
    }

    // already open on that screen, under that icon?
    function isAt(output, x) {
        return open && screen === target(output) && (x === undefined || Math.abs(x - anchorX) < 1);
    }

    // clicking another icon while open moves the popover there instead
    function toggle(output, x) {
        if (isAt(output, x))
            close();
        else
            show(output, x);
    }

    function show(output, x) {
        screen = target(output);
        anchorX = x ?? -1;
        submenu = "";
        notifsExpanded = false;
        open = true;
        refresh();
    }

    // open with a submenu expanded (bar modules); toggles if already shown
    function openSubmenu(output, name, x) {
        if (isAt(output, x) && submenu === name) {
            close();
            return;
        }
        show(output, x);
        submenu = name;
    }

    function showNotifications(output, x) {
        show(output, x);
        notifsExpanded = true;
    }

    function close() {
        open = false;
        submenu = "";
    }

    function toggleSubmenu(name) {
        submenu = submenu === name ? "" : name;
    }

    // ── system state ──────────────────────────────────────
    function refresh() {
        stateProc.running = true;
    }

    function setNightLight(on) {
        nightLight = on;
        if (on)
            // fixed "always night": sunrise 23:59, sunset 00:00
            Quickshell.execDetached(["wlsunset", "-t", "3500", "-T", "3501", "-S", "23:59", "-s", "00:00", "-d", "60"]);
        else
            Theme.run("pkill -x wlsunset");
    }

    function toggleDarkStyle() {
        darkStyle = !darkStyle;
        Theme.run("toggle-dark-mode.sh");
        delayedRefresh.restart();
    }

    function setAirplane(on) {
        airplane = on;
        Theme.run(on ? "rfkill block all" : "rfkill unblock all");
        delayedRefresh.restart();
    }

    function setBrightness(v) {
        brightness = Math.max(0.01, Math.min(1, v));
        brightnessDebounce.restart();
    }

    Timer {
        id: brightnessDebounce
        interval: 30
        onTriggered: Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(root.brightness * 100) + "%"])
    }

    Timer {
        id: delayedRefresh
        interval: 1500
        onTriggered: root.refresh()
    }

    Timer {
        interval: 5000
        running: root.open
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: stateProc
        command: ["sh", "-c", `
            pgrep -x wlsunset >/dev/null && echo night=1 || echo night=0
            echo "dark=$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null)"
            s=$(rfkill -n -o SOFT 2>/dev/null | tr -d ' ')
            [ -n "$s" ] && ! echo "$s" | grep -qvx blocked && echo airplane=1 || echo airplane=0
            ls /sys/class/backlight/* >/dev/null 2>&1 && echo "backlight=$(brightnessctl -m -c backlight | cut -d, -f4 | tr -d %)"
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {};
                for (const line of text.trim().split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0)
                        kv[line.slice(0, i)] = line.slice(i + 1);
                }
                root.nightLight = kv.night === "1";
                root.darkStyle = (kv.dark ?? "").includes("dark");
                root.airplane = kv.airplane === "1";
                root.hasBacklight = kv.backlight !== undefined && kv.backlight !== "";
                if (root.hasBacklight && !brightnessDebounce.running)
                    root.brightness = parseInt(kv.backlight) / 100;
            }
        }
    }

    Component.onCompleted: refresh()
}
