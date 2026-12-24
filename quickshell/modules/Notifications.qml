import QtQuick
import qs
import qs.components
import qs.services

// Notification bell: opens the quick settings / notifications popover.
//   left: toggle popover   right: Do Not Disturb   middle: clear all
Module {
    id: root

    property string output: ""

    readonly property bool has: Notifs.count > 0

    text: Notifs.dnd ? (has ? "󰂠" : "󰪓") : (has ? "󱅫" : "󰂜")
    fg: Notifs.dnd ? Theme.fgDark : Theme.fg
    bg: Panel.open && Panel.screen === output ? Theme.bgHighlight : "transparent"
    fontSize: 16
    padding: 10
    tooltip: (Notifs.count === 0 ? "No notifications" : Notifs.count === 1 ? "1 notification" : Notifs.count + " notifications") + (Notifs.dnd ? " (Do Not Disturb)" : "")

    onClicked: m => {
        if (m.button === Qt.RightButton)
            Notifs.dnd = !Notifs.dnd;
        else if (m.button === Qt.MiddleButton)
            Notifs.clearAll();
        else
            Panel.toggle(root.output, root.centerX());
    }
}
