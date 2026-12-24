import QtQuick
import qs

// Expanded menu of a toggle/slider (Wi-Fi networks, audio outputs...).
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property bool active: true
    // expanded: grows open with the content sliding and fading in
    property bool open: false
    default property alias items: list.data

    implicitHeight: col.implicitHeight + 24
    height: open ? implicitHeight : 0
    visible: height > 0.5
    clip: true
    radius: 18
    color: Theme.surface
    opacity: open ? 1 : 0
    scale: open ? 1 : 0.97
    transformOrigin: Item.Top

    Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

    Column {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 2
        opacity: root.open ? 1 : 0
        transform: Translate {
            y: root.open ? 0 : -10
            Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: root.open ? 260 : 120; easing.type: Easing.OutCubic } }

        Row {
            spacing: 10
            bottomPadding: 6

            Rectangle {
                width: 32
                height: 32
                radius: 16
                color: root.active ? Theme.accent : Theme.surfaceHover

                Text {
                    anchors.centerIn: parent
                    text: root.icon
                    color: root.active ? Theme.accentFg : Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 15
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                color: Theme.fg
                font.family: Theme.uiFont
                font.pixelSize: 15
                font.weight: Font.Bold
            }
        }

        Column {
            id: list
            width: parent.width
            spacing: 2
        }
    }
}
