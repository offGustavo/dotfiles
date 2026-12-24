import QtQuick
import qs

// One row of a SubMenu.
Rectangle {
    id: root

    property string icon: ""
    property string text: ""
    property string detail: ""
    property bool checked: false
    property bool separator: false

    signal clicked

    width: parent?.width ?? 0
    implicitHeight: separator ? 9 : 38
    radius: 10
    color: !separator && mouse.containsMouse ? Theme.surfaceHover : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

    Rectangle {
        visible: root.separator
        anchors.centerIn: parent
        width: parent.width - 16
        height: 1
        color: Theme.surfaceAlt
    }

    Text {
        id: iconText
        visible: !root.separator
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        width: 18
        text: root.icon
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: 14
    }

    Text {
        visible: !root.separator
        anchors { left: iconText.right; leftMargin: 8; right: detailText.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: root.text
        elide: Text.ElideRight
        color: Theme.fg
        font.family: Theme.uiFont
        font.pixelSize: 13
        font.weight: root.checked ? Font.DemiBold : Font.Normal
    }

    Text {
        id: detailText
        visible: !root.separator
        anchors { right: check.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        text: root.detail
        color: Theme.fgDark
        font.family: Theme.font
        font.pixelSize: 12
    }

    Text {
        id: check
        visible: !root.separator
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        width: 14
        text: root.checked ? "" : ""
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: 12
    }

    MouseArea {
        id: mouse
        visible: !root.separator
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
