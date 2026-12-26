import QtQuick
import qs

// GNOME quick settings toggle: rounded pill with icon, title, optional
// subtitle and an optional arrow segment that opens a submenu.
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool hasMenu: false
    property bool menuOpen: false

    signal toggled
    signal menuRequested

    readonly property color fgColor: active ? Theme.accentFg : Theme.fg

    implicitHeight: 52
    radius: height / 2
    color: active ? Theme.accent : Theme.surface
    Behavior on color { ColorAnimation { duration: 120 } }

    // main (toggle) segment
    Rectangle {
        id: main
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: root.hasMenu ? arrow.left : parent.right }
        topLeftRadius: root.radius
        bottomLeftRadius: root.radius
        topRightRadius: root.hasMenu ? 0 : root.radius
        bottomRightRadius: root.hasMenu ? 0 : root.radius
        color: mainMouse.containsMouse ? Qt.alpha(Theme.overlay, 0.08) : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }

        Text {
            id: iconText
            anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
            text: root.icon
            color: root.fgColor
            font.family: Theme.font
            font.pixelSize: 16
        }

        Column {
            anchors { left: iconText.right; leftMargin: 12; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }

            Text {
                width: parent.width
                text: root.title
                elide: Text.ElideRight
                color: root.fgColor
                font.family: Theme.uiFont
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }

            Text {
                width: parent.width
                visible: root.subtitle !== ""
                text: root.subtitle
                elide: Text.ElideRight
                color: root.fgColor
                opacity: 0.85
                font.family: Theme.uiFont
                font.pixelSize: 12
            }
        }

        MouseArea {
            id: mainMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled()
        }
    }

    // arrow (submenu) segment
    Rectangle {
        id: arrow
        visible: root.hasMenu
        width: root.hasMenu ? 40 : 0
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        topRightRadius: root.radius
        bottomRightRadius: root.radius
        color: arrowMouse.containsMouse ? Qt.alpha(Theme.overlay, 0.12) : Qt.rgba(0, 0, 0, root.active ? 0.12 : 0.08)
        Behavior on color { ColorAnimation { duration: 120 } }

        Text {
            anchors.centerIn: parent
            text: ""
            rotation: root.menuOpen ? 90 : 0
            Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            color: root.fgColor
            font.family: Theme.font
            font.pixelSize: 11
        }

        MouseArea {
            id: arrowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.menuRequested()
        }
    }
}
