import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import qs
import qs.components
import qs.services

// Windows-style tray: pinned icons on the bar, everything else in an
// overflow flyout behind the chevron. Drag icons from the flyout to the
// bar to pin them (and drop them anywhere between pinned icons to
// reorder); drag them back onto the chevron or the flyout to unpin.
Item {
    id: root

    required property var bar

    readonly property var items: SystemTray.items.values
    readonly property var pinnedItems: TrayPins.pinned.map(id => items.find(i => i.id === id)).filter(i => i !== undefined)
    readonly property var hiddenItems: items.filter(i => !TrayPins.isPinned(i.id))
    property bool flyoutOpen: false
    // insertion index while something is dragged over the bar (-1: none)
    property int dropIndex: -1

    visible: items.length > 0
    implicitWidth: row.implicitWidth + 12
    implicitHeight: Theme.barHeight

    onHiddenItemsChanged: if (hiddenItems.length === 0 && !TrayPins.dragging) flyoutOpen = false

    // close the flyout when the panel opens
    Connections {
        target: Panel
        function onOpenChanged() { if (Panel.open) root.flyoutOpen = false; }
    }

    // dropping the last hidden icon on the bar ends the drag after the
    // list changed: close the (now empty) flyout then
    Connections {
        target: TrayPins
        function onDraggingChanged() { if (!TrayPins.dragging && root.hiddenItems.length === 0) root.flyoutOpen = false; }
    }

    // centre of the chevron, taken when the flyout opens
    property real flyoutX: 0
    onFlyoutOpenChanged: if (flyoutOpen) flyoutX = chevron.mapToItem(null, chevron.width / 2, 0).x

    Row {
        id: row
        anchors.centerIn: parent
        height: parent.height
        spacing: 4

        // ── overflow chevron ──
        Rectangle {
            id: chevron
            visible: root.hiddenItems.length > 0 || TrayPins.dragging
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22
            radius: 6
            color: chevronDrop.containsDrag ? Theme.accent : (root.flyoutOpen || chevronMouse.containsMouse) ? Theme.bgHighlight : "transparent"

            Text {
                anchors.centerIn: parent
                text: root.flyoutOpen ? "" : ""
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: 11
            }

            MouseArea {
                id: chevronMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.flyoutOpen = !root.flyoutOpen
            }

            // drop here to unpin; hovering a drag opens the flyout
            DropArea {
                id: chevronDrop
                anchors.fill: parent
                keys: [TrayPins.mime]
                onEntered: root.flyoutOpen = true
                onDropped: d => {
                    TrayPins.unpin(d.getDataAsString(TrayPins.mime));
                    d.accept(Qt.MoveAction);
                }
            }
        }

        // ── pinned icons ──
        Item {
            id: pinnedArea
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(pinnedRow.implicitWidth, TrayPins.dragging ? 30 : 0)
            height: parent.height

            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                visible: TrayPins.dragging && root.pinnedItems.length === 0
                radius: 6
                color: "transparent"
                border.width: 1
                border.color: pinDrop.containsDrag ? Theme.accent : Theme.fgDark
            }

            Row {
                id: pinnedRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    id: pinnedRepeater
                    model: root.pinnedItems

                    TrayIcon {
                        required property var modelData
                        anchors.verticalCenter: parent.verticalCenter
                        item: modelData
                        window: root.bar
                        size: 22
                    }
                }
            }

            // insertion marker
            Rectangle {
                visible: pinDrop.containsDrag && root.dropIndex >= 0
                width: 2
                height: 18
                radius: 1
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.accent
                x: {
                    const n = root.pinnedItems.length;
                    if (n === 0)
                        return parent.width / 2 - 1;
                    const i = Math.min(root.dropIndex, n);
                    return i === n ? pinnedRow.implicitWidth : i * 26 - 3;
                }
            }

            DropArea {
                id: pinDrop
                anchors.fill: parent
                anchors.leftMargin: -2
                anchors.rightMargin: -6
                keys: [TrayPins.mime]

                function indexAt(x) {
                    return Math.max(0, Math.min(root.pinnedItems.length, Math.round(x / 26)));
                }

                onPositionChanged: d => root.dropIndex = indexAt(d.x)
                onEntered: d => root.dropIndex = indexAt(d.x)
                onExited: root.dropIndex = -1
                onDropped: d => {
                    TrayPins.pin(d.getDataAsString(TrayPins.mime), indexAt(d.x));
                    root.dropIndex = -1;
                    d.accept(Qt.MoveAction);
                }
            }
        }
    }

    // ── overflow flyout ──
    // A full-screen overlay (not a grabbing popup: niri dismisses those
    // when a drag starts, which cancelled dragging icons out of it).
    // Clicking anywhere outside the box closes it; while dragging only the
    // box takes input, so drops reach the bar.
    PanelWindow {
        id: flyout

        readonly property int cols: Math.max(1, Math.min(4, root.hiddenItems.length))
        readonly property int cell: 36

        screen: root.bar.screen
        visible: root.flyoutOpen && root.visible
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-tray"
        mask: TrayPins.dragging ? boxRegion : null

        Region {
            id: boxRegion
            item: box
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: root.flyoutOpen = false
        }

        Rectangle {
            id: box

            x: Math.max(8, Math.min(flyout.width - width - 8, root.flyoutX - width / 2))
            y: Theme.barHeight + 6
            implicitWidth: Math.max(grid.implicitWidth, hint.implicitWidth) + 16
            implicitHeight: (root.hiddenItems.length > 0 ? grid.implicitHeight : hint.implicitHeight) + 16
            width: implicitWidth
            height: implicitHeight
            radius: 10
            color: Theme.bg
            border.width: 1
            border.color: flyoutDrop.containsDrag ? Theme.accent : Theme.surfaceHover

            opacity: flyout.visible ? 1 : 0
            transform: Translate {
                y: flyout.visible ? 0 : -6
                Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            // swallow clicks so they don't reach the close area
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            Text {
                id: hint
                visible: root.hiddenItems.length === 0
                anchors.centerIn: parent
                padding: 8
                text: "Drop here to hide"
                color: Theme.fgDark
                font.family: Theme.uiFont
                font.pixelSize: 12
            }

            Grid {
                id: grid
                anchors.centerIn: parent
                columns: flyout.cols

                Repeater {
                    model: root.hiddenItems

                    Item {
                        required property var modelData
                        width: flyout.cell
                        height: flyout.cell

                        TrayIcon {
                            anchors.centerIn: parent
                            item: parent.modelData
                            // menus open from the bar (under the chevron), so
                            // they outlive the flyout, which closes
                            window: root.bar
                            menuAnchor: chevron
                            size: 30
                            iconSize: 18
                            onActivated: root.flyoutOpen = false
                        }
                    }
                }
            }

            // drop a pinned icon here to unpin it
            DropArea {
                id: flyoutDrop
                anchors.fill: parent
                keys: [TrayPins.mime]
                onDropped: d => {
                    TrayPins.unpin(d.getDataAsString(TrayPins.mime));
                    d.accept(Qt.MoveAction);
                }
            }
        }
    }
}
