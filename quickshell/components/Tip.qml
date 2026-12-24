import QtQuick
import Quickshell
import qs

// Tooltip shown under `target` after a short hover delay.
Item {
    id: root

    required property Item target
    property string text: ""
    property bool show: false
    property int format: Text.PlainText
    property bool mono: false

    property bool armed: false
    onShowChanged: if (!show) armed = false

    Timer {
        interval: 400
        running: root.show && root.text !== ""
        onTriggered: root.armed = true
    }

    LazyLoader {
        active: root.armed && root.show && root.text !== ""

        PopupWindow {
            anchor.item: root.target
            anchor.edges: Edges.Bottom
            anchor.gravity: Edges.Bottom
            anchor.margins.top: 4
            visible: true
            color: "transparent"
            implicitWidth: label.implicitWidth + 12
            implicitHeight: label.implicitHeight + 8

            Rectangle {
                anchors.fill: parent
                color: Theme.bgHighlight
                border.color: Theme.fgDark
                border.width: 1
                radius: 6

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: root.text
                    textFormat: root.format
                    color: Theme.fg
                    font.family: root.mono ? Theme.monoFont : Theme.font
                    font.pixelSize: Theme.fontSize
                }
            }
        }
    }
}
