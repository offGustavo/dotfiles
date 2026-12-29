import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// On-screen notification popups (top right, under the bar), shown on the
// focused output. Hovering pauses their timeout.
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string target: Compositor.focusedOutput || (Quickshell.screens[0]?.name ?? "")
    readonly property var shown: Notifs.popups.slice(0, 4).map(p => p.n)

    visible: shown.length > 0 && !Panel.open && (modelData?.name ?? "") === target
    color: "transparent"
    anchors { top: true; right: true }
    margins { top: 6; right: 8 }
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notifications"

    implicitWidth: 400
    implicitHeight: Math.max(1, col.implicitHeight)

    HoverHandler {
        onHoveredChanged: Notifs.popupsHovered = hovered
    }

    Column {
        id: col
        width: parent.width
        spacing: 8

        Repeater {
            model: ScriptModel {
                values: win.shown
            }

            NotifCard {
                id: card
                required property var modelData
                width: col.width
                notif: modelData
                popup: true
                baseColor: Theme.bg

                opacity: 0
                Component.onCompleted: appear.start()

                ParallelAnimation {
                    id: appear
                    NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
                    NumberAnimation { target: card; property: "x"; from: 40; to: 0; duration: 220; easing.type: Easing.OutCubic }
                }
            }
        }
    }
}
