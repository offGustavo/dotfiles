import QtQuick
import qs

// Round icon button (header buttons, collapsed toggles, media controls).
Rectangle {
    id: root

    property string icon: ""
    property bool active: false
    property int size: 40
    property int iconSize: 16
    property color baseColor: Theme.surface
    property string tooltip: ""
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: size
    implicitHeight: size
    radius: height / 2
    color: active ? (hovered ? Qt.lighter(Theme.accent, 1.12) : Theme.accent) : (hovered ? Theme.surfaceHover : baseColor)
    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.active ? Theme.accentFg : Theme.fg
        font.family: Theme.font
        font.pixelSize: root.iconSize
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Tip {
        target: root
        text: root.tooltip
        show: mouse.containsMouse
    }
}
