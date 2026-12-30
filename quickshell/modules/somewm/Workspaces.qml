import QtQuick
import qs
import qs.services

// somewm tags of this output, styled like the niri workspaces.
//   left click: view tag   scroll: previous / next tag with clients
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
            // tags that have windows, plus the active ones even if empty
            model: SomeWM.tagsOn(root.output).filter(t => t.is_active || t.client_count > 0)

            Rectangle {
                id: tag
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
                    color: tag.modelData.is_urgent ? Theme.red : tag.active ? Theme.blue : mouse.containsMouse ? Theme.bgHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: tag.modelData.name
                    color: tag.active || tag.modelData.is_urgent ? Theme.bg : mouse.containsMouse ? Theme.fg : Theme.fgDark
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: SomeWM.viewTag(root.output, tag.modelData.index)
                }
            }
        }
    }

    WheelHandler {
        onWheel: e => e.angleDelta.y > 0 ? SomeWM.viewPrev() : SomeWM.viewNext()
    }
}
