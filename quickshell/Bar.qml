import QtQuick
import Quickshell
import qs
import qs.modules

PanelWindow {
    id: bar

    readonly property string output: screen?.name ?? ""

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.bg

    // ── Left ──────────────────────────────────────────────
    Row {
        id: left
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }

        Logo {}
        Clock {}
        Cpu {}
        Memory {}
        Temperature {}
        Weather {}
        Workspaces { output: bar.output }
        Layout { output: bar.output }
    }

    // ── Middle: window list (awesomeWM tasklist) ─────────
    Tasklist {
        output: bar.output
        anchors {
            left: left.right
            right: right.left
            top: parent.top
            bottom: parent.bottom
            leftMargin: 6
            rightMargin: 6
        }
    }

    // ── Right ─────────────────────────────────────────────
    Row {
        id: right
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }

        PrivacyDots {}
        Tray { bar: bar }
        Language {}
        Backlight {}
        // volume, bluetooth and network highlight together, as one item
        Item {
            implicitWidth: statusRow.implicitWidth
            height: parent.height

            Rectangle {
                anchors.fill: parent
                color: statusHover.hovered ? Theme.bgHighlight : "transparent"
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            HoverHandler {
                id: statusHover
            }

            Row {
                id: statusRow
                height: parent.height

                Volume { output: bar.output; hoverable: false; padding: 6 }
                Bluetooth { output: bar.output; hoverable: false; padding: 6 }
                Network { output: bar.output; hoverable: false; padding: 6 }
            }
        }
        Battery { output: bar.output }
        Notifications { output: bar.output }
    }
}
