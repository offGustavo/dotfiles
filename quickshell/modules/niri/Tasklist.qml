import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.services

// awesomeWM-style tasklist: every window of the active workspace on this
// output, in column order, sharing the free width equally.
// Windows sharing a niri column (tabbed or stacked, like a group in the
// awesome config) are marked with ⧉ and joined by a line on top.
//   left click: focus   middle click: close   scroll: cycle focus
Item {
    id: root

    required property string output

    readonly property var workspace: Niri.activeWorkspaceOn(output)
    readonly property var tasks: workspace ? Niri.windowsOn(workspace.id) : []
    readonly property real maxTaskWidth: 320

    // column index of a tiled window, -1 for floating ones
    function columnOf(t) {
        return t.is_floating ? -1 : (t.layout?.pos_in_scrolling_layout?.[0] ?? -1);
    }

    function groupSize(t) {
        const col = columnOf(t);
        return col < 0 ? 1 : tasks.filter(o => columnOf(o) === col).length;
    }

    clip: true

    function cycle(step) {
        if (tasks.length === 0)
            return;
        let i = tasks.findIndex(t => t.is_focused);
        i = i < 0 ? 0 : (i + step + tasks.length) % tasks.length;
        Niri.focusWindow(tasks[i].id);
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
                required property int index
                readonly property bool focused: modelData.is_focused
                readonly property int column: root.columnOf(modelData)
                readonly property bool grouped: root.groupSize(modelData) > 1
                readonly property bool groupFocused: grouped && root.tasks.some(t => t.is_focused && root.columnOf(t) === column)
                readonly property bool lastInGroup: index === root.tasks.length - 1 || root.columnOf(root.tasks[index + 1]) !== column

                width: Math.min(root.maxTaskWidth, (row.width - row.spacing * (root.tasks.length - 1)) / root.tasks.length)
                height: row.height
                color: modelData.is_urgent ? Theme.red : focused ? Theme.bgHighlight : mouse.containsMouse ? Qt.alpha(Theme.bgHighlight, 0.5) : "transparent"
                Behavior on color { ColorAnimation { duration: 150 } }

                // group line, bridging the gap to the next member
                Rectangle {
                    visible: task.grouped
                    anchors { left: parent.left; top: parent.top; right: parent.right; rightMargin: task.lastInGroup ? 0 : -row.spacing }
                    height: 2
                    color: task.groupFocused ? Theme.blue : Theme.fgDark
                    opacity: task.groupFocused ? 1 : 0.6
                }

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
                        source: root.iconFor(task.modelData.app_id ?? "")
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 16 - parent.spacing
                        elide: Text.ElideRight
                        text: (task.modelData.is_floating ? "✈ " : "") + (task.grouped ? "⧉ " : "") + (task.modelData.title || task.modelData.app_id || "")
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
                            Niri.closeWindow(task.modelData.id);
                        else
                            Niri.focusWindow(task.modelData.id);
                    }
                }
            }
        }
    }

    WheelHandler {
        onWheel: e => root.cycle(e.angleDelta.y > 0 ? -1 : 1)
    }
}
