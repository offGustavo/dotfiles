import QtQuick
import qs

// GNOME quick settings slider: a pill whose filled part carries the icon,
// with an optional arrow segment on the right for a submenu.
Item {
    id: root

    property string icon: ""
    property real value: 0
    property bool muted: false
    property bool hasMenu: false
    property bool menuOpen: false

    signal moved(real value)
    signal iconClicked
    signal menuRequested

    implicitHeight: 42

    Rectangle {
        id: track
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: root.hasMenu ? arrow.left : parent.right; rightMargin: root.hasMenu ? 2 : 0 }
        topLeftRadius: height / 2
        bottomLeftRadius: height / 2
        topRightRadius: root.hasMenu ? 0 : height / 2
        bottomRightRadius: root.hasMenu ? 0 : height / 2
        color: Theme.surface

        Rectangle {
            id: fill
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: Math.max(height, Math.min(1, root.value) * track.width)
            radius: height / 2
            // near the end, the right corners straighten to the track's own
            // (square next to the menu arrow), so 100% fills it completely
            topRightRadius: Math.min(height / 2, Math.max(track.topRightRadius, track.width - width))
            bottomRightRadius: topRightRadius
            color: root.muted ? Theme.surfaceAlt : (drag.containsMouse || drag.pressed ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
            Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: 80 } }

            Text {
                anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                text: root.icon
                color: Theme.accentFg
                font.family: Theme.font
                font.pixelSize: 18
            }
        }

        MouseArea {
            id: drag
            property real pressX: 0
            property bool moved: false

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            function set(x) {
                root.moved(Math.max(0, Math.min(1, x / width)));
            }

            onPressed: m => {
                pressX = m.x;
                moved = false;
                if (m.x > 40)
                    set(m.x);
            }
            onPositionChanged: m => {
                if (!pressed)
                    return;
                if (Math.abs(m.x - pressX) > 3)
                    moved = true;
                if (moved || pressX > 40)
                    set(m.x);
            }
            onReleased: m => {
                if (!moved && pressX <= 40)
                    root.iconClicked();
            }
            onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }

    Rectangle {
        id: arrow
        visible: root.hasMenu
        width: root.hasMenu ? 38 : 0
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        topRightRadius: height / 2
        bottomRightRadius: height / 2
        color: arrowMouse.containsMouse ? Theme.surfaceHover : Theme.surface

        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -2
            text: ""
            rotation: root.menuOpen ? 90 : 0
            Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            color: Theme.fg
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
