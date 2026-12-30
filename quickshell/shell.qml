//@ pragma UseQApplication
// Quickshell bar for niri, Mango and somewm, a port of ../waybar with an
// awesomeWM-style window list in the middle, a GNOME-style quick settings
// popover and a notification daemon (replaces swaync).
// Compositor-specific bar modules live in modules/<compositor>/ and are
// picked at runtime (services/Compositor.qml).
//
//   run:     qs   (or: qs -p ~/dotfiles/quickshell)
//   toggle:  qs ipc call bar toggle
//   panel:   qs ipc call panel toggle | notifications | close | submenu wifi
//   notifs:  qs ipc call notifications toggleDnd | clear | dismissPopups
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

ShellRoot {
    id: root

    property bool barVisible: true

    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
            visible: root.barVisible
        }
    }

    Variants {
        model: Quickshell.screens
        QuickSettings {}
    }

    Variants {
        model: Quickshell.screens
        NotificationPopups {}
    }

    IpcHandler {
        target: "bar"
        function toggle(): void { root.barVisible = !root.barVisible; }
        function show(): void { root.barVisible = true; }
        function hide(): void { root.barVisible = false; }
    }

    IpcHandler {
        target: "panel"
        function toggle(): void { Panel.toggle(""); }
        function close(): void { Panel.close(); }
        // audio | wifi | bluetooth | power
        function submenu(name: string): void { Panel.openSubmenu("", name); }
        function open(): void { Panel.show(""); }
        function notifications(): void {
            if (Panel.open && Panel.notifsExpanded)
                Panel.close();
            else
                Panel.showNotifications("");
        }
    }

    IpcHandler {
        target: "notifications"
        function toggleDnd(): void { Notifs.dnd = !Notifs.dnd; }
        function clear(): void { Notifs.clearAll(); }
        function dismissPopups(): void { Notifs.dismissPopups(); }
    }
}
