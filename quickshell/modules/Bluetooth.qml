import QtQuick
import Quickshell.Bluetooth
import qs
import qs.components
import qs.services

Module {
    id: root

    property string output: ""

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connected: Bluetooth.devices.values.filter(d => d.connected)
    readonly property var first: connected[0] ?? null

    // shown while off too, so the menu can turn it back on
    visible: adapter !== null
    fg: adapter?.enabled ? Theme.fg : Theme.fgDark
    text: {
        if (!adapter?.enabled)
            return "󰂲";
        if (!first)
            return "󰂯";
        let s = "󰂯 " + first.name;
        if (first.batteryAvailable)
            s += " " + Math.round(first.battery * 100) + "%";
        return s;
    }
    tooltip: {
        let s = (adapter?.name ?? "") + "\t" + (adapter?.adapterId ?? "") + "\n\n" + connected.length + " connected";
        for (const d of connected)
            s += "\n" + d.name + "\t" + d.address + (d.batteryAvailable ? "\t" + Math.round(d.battery * 100) + "%" : "");
        return s;
    }

    onClicked: m => {
        if (m.button === Qt.MiddleButton)
            Theme.run("adw-bluetooth");
        else
            Panel.toggle(root.output, root.centerX());
    }
}
