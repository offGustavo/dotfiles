import QtQuick
import qs
import qs.services

Item {
    id: root

    required property string output

    implicitWidth: row.implicitWidth + 8
    implicitHeight: Theme.barHeight

    Row {
        id: row
        anchors.centerIn: parent
        height: parent.height

        Repeater {
            // workspaces that have windows, plus the active one even if empty
            model: Niri.workspacesOn(root.output).filter(w => w.is_active || Niri.windows.some(win => win.workspace_id === w.id))

            Rectangle {
                id: ws
                required property var modelData
                readonly property bool active: modelData.is_active

                anchors.verticalCenter: parent.verticalCenter
                width: label.implicitWidth + 24 + 4 // padding 0 12px, margin 0 2px
                height: parent.height - 6
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 2
                    anchors.rightMargin: 2
                    radius: 5
                    color: ws.modelData.is_urgent ? Theme.red : ws.active ? Theme.blue : mouse.containsMouse ? Theme.bgHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: ws.modelData.name ?? ws.modelData.idx
                    color: ws.active || ws.modelData.is_urgent ? Theme.bg : mouse.containsMouse ? Theme.fg : Theme.fgDark
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Niri.focusWorkspace(ws.modelData.id)
                }
            }
        }
    }

    WheelHandler {
        onWheel: e => Niri.action(e.angleDelta.y > 0 ? "FocusWorkspaceUp" : "FocusWorkspaceDown")
    }
}
