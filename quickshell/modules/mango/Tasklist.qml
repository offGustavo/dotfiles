import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.services

// awesomeWM-style tasklist: every window on the active tag(s) of this
// output, left to right, sharing the free width equally. Windows in a
// Mango group are marked with ⧉.
//   left click: focus   middle click: close   scroll: cycle focus
Item {
    id: root

    required property string output

    readonly property var tasks: Mango.clientsOn(output)
    readonly property real maxTaskWidth: 320

    clip: true

    function cycle(step) {
        if (tasks.length === 0)
            return;
        let i = tasks.findIndex(t => t.is_focused);
        i = i < 0 ? 0 : (i + step + tasks.length) % tasks.length;
        Mango.focusClient(tasks[i].id);
    }

    function iconFor(appId) {
        const entry = DesktopEntries.heuristicLookup(appId);
        return Quickshell.iconPath(entry?.icon ?? appId, "application-x-executable");
    }

    Row {
        id: row
        anchors.fill: parent
        spacing: 2

        Repeater {
            model: root.tasks

            Rectangle {
                id: task
                required property var modelData
                readonly property bool focused: modelData.is_focused

                width: Math.min(root.maxTaskWidth, (row.width - row.spacing * (root.tasks.length - 1)) / root.tasks.length)
                height: row.height
                color: modelData.is_urgent ? Theme.red : focused ? Theme.bgHighlight : mouse.containsMouse ? Qt.alpha(Theme.bgHighlight, 0.5) : "transparent"
                Behavior on color { ColorAnimation { duration: 150 } }

                Rectangle {
                    visible: task.focused
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 2
                    color: Theme.blue
                }

                Row {
                    anchors {
                        fill: parent
                        leftMargin: 6
                        rightMargin: 6
                    }
                    spacing: 6

                    IconImage {
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 16
                        source: root.iconFor(task.modelData.appid ?? "")
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 16 - parent.spacing
                        elide: Text.ElideRight
                        text: (task.modelData.is_floating ? "✈ " : "") + (task.modelData.is_group ? "⧉ " : "") + (task.modelData.title || task.modelData.appid || "")
                        color: task.modelData.is_urgent ? Theme.bg : task.focused ? Theme.fg : Theme.fgDark
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: m => {
                        if (m.button === Qt.MiddleButton)
                            Mango.closeClient(task.modelData.id);
                        else
                            Mango.focusClient(task.modelData.id);
                    }
                }
            }
        }
    }

    WheelHandler {
        onWheel: e => root.cycle(e.angleDelta.y > 0 ? -1 : 1)
    }
}
