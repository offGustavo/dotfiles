import QtQuick
import qs

// One bar module: optional text, extra children, hover highlight,
// click/scroll signals and a tooltip. Mirrors the shared module look in
// ../waybar/config.css.
Item {
    id: root

    property string text: ""
    property color fg: Theme.fg
    property color bg: "transparent"
    property int padding: 8
    property int fontSize: Theme.fontSize
    property bool hoverable: true
    property real rightRadius: 0
    property string tooltip: ""
    property int tooltipFormat: Text.PlainText
    property bool tooltipMono: false
    readonly property bool hovered: mouse.containsMouse
    default property alias content: row.data

    signal clicked(var mouse)

    // horizontal centre in window (= screen, the bar spans it) coords,
    // for popovers that open under the module
    function centerX() {
        return mapToItem(null, width / 2, 0).x;
    }
    signal scrolled(int steps)

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        topRightRadius: root.rightRadius
        bottomRightRadius: root.rightRadius
        color: root.bg.a > 0 ? root.bg : (root.hoverable && mouse.containsMouse ? Theme.bgHighlight : "transparent")
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            visible: root.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.fg
            font.family: Theme.font
            font.pixelSize: root.fontSize
        }
    }

    MouseArea {
        id: mouse
        property real acc: 0
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => root.clicked(m)
        onWheel: w => {
            acc += w.angleDelta.y;
            while (Math.abs(acc) >= 120) {
                const s = acc > 0 ? 1 : -1;
                acc -= s * 120;
                root.scrolled(s);
            }
        }
    }

    Tip {
        target: root
        text: root.tooltip
        show: mouse.containsMouse
        format: root.tooltipFormat
        mono: root.tooltipMono
    }
}
