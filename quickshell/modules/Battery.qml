import QtQuick
import Quickshell.Services.UPower
import qs
import qs.components
import qs.services

// Hidden when there is no laptop battery.
Module {
    id: root

    property string output: ""

    readonly property var dev: UPower.displayDevice
    readonly property int pct: Math.round((dev?.percentage ?? 0) * 100)
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging
    readonly property bool plugged: charging || dev?.state === UPowerDeviceState.FullyCharged || dev?.state === UPowerDeviceState.PendingCharge
    readonly property bool critical: !plugged && pct <= 20
    readonly property bool warning: !plugged && pct <= 30
    readonly property var icons: ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂁", "󰁹"]
    property bool blink: false

    function duration(s) {
        if (!s) return "";
        const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60);
        return h + " h " + m + " min";
    }

    visible: dev?.isLaptopBattery ?? false
    text: pct + "% " + (pct >= 95 && plugged ? "󰁹" : plugged && !charging ? "󰂄" : icons[Math.min(icons.length - 1, Math.floor(pct / (100 / icons.length)))])
    bg: (charging || plugged) ? Theme.green : critical ? (blink ? Theme.fg : Theme.red) : warning ? Theme.orange : "transparent"
    fg: (charging || plugged || warning) ? Theme.bg : Theme.fg
    tooltip: pct + "% | " + duration(charging ? dev?.timeToFull : dev?.timeToEmpty) + "\n" + (dev?.changeRate ?? 0).toFixed(1) + " W"
    // GNOME-style power menu (quick settings "session" submenu) under the icon
    onClicked: Panel.openSubmenu(root.output, "session", root.centerX())

    Timer {
        interval: 600
        running: root.visible && root.critical
        repeat: true
        onTriggered: root.blink = !root.blink
        onRunningChanged: if (!running) root.blink = false
    }
}
