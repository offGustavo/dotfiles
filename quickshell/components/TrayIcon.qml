import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs
import qs.services

// One tray icon. Click: activate, right: menu, middle: secondary action,
// scroll: scroll. Drag it between the bar and the overflow flyout.
Item {
    id: root

    required property SystemTrayItem item
    // window the item lives in (for the menu position)
    required property var window
    // item (inside `window`) the menu opens under
    property Item menuAnchor: root
    property int size: 18
    property int iconSize: 16
    readonly property bool hovered: mouse.containsMouse
    readonly property bool dragActive: mouse.drag.active

    signal activated

    implicitWidth: size
    implicitHeight: size

    // An icon name missing from every theme renders as a checkerboard
    // (Quickshell does not fall back to the item's pixmap), so show a
    // glyph instead.
    readonly property string themeName: {
        const m = (item?.icon ?? "").match(/^image:\/\/icon\/([^?]+)$/);
        return m ? m[1] : "";
    }
    readonly property bool missing: themeName !== "" && Quickshell.iconPath(themeName, true) === ""

    Rectangle {
        id: visual
        anchors.fill: parent
        radius: 6
        color: root.item?.status === Status.NeedsAttention ? Theme.red : root.hovered ? Theme.surfaceHover : "transparent"
        opacity: root.dragActive ? 0.3 : 1

        IconImage {
            visible: !root.missing
            anchors.centerIn: parent
            implicitSize: root.iconSize
            source: root.missing ? "" : (root.item?.icon ?? "")
            opacity: root.item?.status === Status.Passive ? 0.5 : 1
        }

        Text {
            visible: root.missing
            anchors.centerIn: parent
            text: ""
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: root.iconSize - 2
        }
    }

    // carries the drag (platform drag-and-drop, so it can cross from the
    // flyout popup to the bar)
    Item {
        id: proxy
        width: root.width
        height: root.height
        Drag.active: mouse.drag.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.MoveAction
        Drag.hotSpot: Qt.point(width / 2, height / 2)
        Drag.mimeData: ({ "application/x-qs-tray": root.item?.id ?? "" })
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        drag.target: proxy
        drag.threshold: 6

        onPressed: m => {
            if (m.button === Qt.LeftButton)
                visual.grabToImage(r => proxy.Drag.imageSource = r.url);
        }
        onReleased: {
            proxy.x = 0;
            proxy.y = 0;
        }
        onClicked: m => {
            const it = root.item;
            if (m.button === Qt.MiddleButton) {
                it.secondaryActivate();
            } else if (m.button === Qt.RightButton || it.onlyMenu) {
                if (it.hasMenu) {
                    const p = root.menuAnchor.mapToItem(root.window.contentItem, 0, root.menuAnchor.height);
                    it.display(root.window, p.x, p.y + 4);
                    root.activated();
                }
            } else {
                it.activate();
                root.activated();
            }
        }
        onWheel: w => root.item.scroll(w.angleDelta.y, false)
    }

    onDragActiveChanged: TrayPins.dragging = dragActive
    // pinning/unpinning moves the icon to the other list, destroying this
    // delegate before its drag ends: reset the flag here then
    Component.onDestruction: if (dragActive) TrayPins.dragging = false
}
