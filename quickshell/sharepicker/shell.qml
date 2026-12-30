// Screen share picker (keyboard and mouse) for xdg-desktop-portal-wlr, styled like
// the libadwaita (GNOME portal) one. Not part of the bar: the portal's chooser
// (mango-share-picker, nixos/modules/desktop/mango.nix) runs it as its own
// instance:
//
//   SHARE_PICKER_IN=in.json SHARE_PICKER_OUT=out qs -p ~/.config/quickshell/sharepicker
//
// in.json:  { dark, monitors: [{name, description}], windows: [{id, appId, title, thumb}] }
//           thumb: image of the window (grim -T <id>, taken by the chooser), since
//           ScreencopyView only captures windows on Hyprland
// out:      "Monitor: <name>" | "Window: <ext-foreign-toplevel id>" | "" (cancel)
//
// Keys:  h j k l / arrows  move        Tab / S-Tab  next / previous control
//        C-Tab             Monitors <-> Windows      Enter / Space  activate
//        Esc / q           cancel
// Mouse: click selects, double-click shares, wheel scrolls, buttons/tabs click.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    id: root

    // ---- data --------------------------------------------------------------
    FileView {
        id: input
        path: Quickshell.env("SHARE_PICKER_IN") ?? ""
        blockLoading: true
    }

    FileView {
        id: output
        path: Quickshell.env("SHARE_PICKER_OUT") ?? ""
        blockWrites: true
        printErrors: false
        atomicWrites: false
    }

    readonly property var data: {
        try {
            return JSON.parse(input.text());
        } catch (e) {
            return { dark: true, monitors: [], windows: [] };
        }
    }
    readonly property var monitors: data.monitors ?? []
    readonly property var windows: data.windows ?? []

    function finish(answer) {
        if (output.path !== "")
            output.setText(answer + "\n");
        else
            console.log(answer);
        Qt.quit();
    }

    // ---- libadwaita palette ------------------------------------------------
    readonly property bool dark: data.dark ?? true
    readonly property color dialogBg: dark ? "#36363a" : "#ffffff"
    readonly property color viewBg: dark ? "#222226" : "#fafafb"
    readonly property color fg: dark ? "#ffffff" : Qt.rgba(0, 0, 6 / 255, 0.8)
    readonly property color dimFg: Qt.alpha(fg, 0.55)
    readonly property color cardBg: dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 6 / 255, 0.05)
    readonly property color buttonBg: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 6 / 255, 0.10)
    readonly property color accent: "#3584e4"
    readonly property color accentFg: "#ffffff"
    readonly property color focusRing: Qt.rgba(53 / 255, 132 / 255, 228 / 255, 0.5)
    readonly property color border: dark ? Qt.rgba(0, 0, 0, 0.36) : Qt.rgba(0, 0, 6 / 255, 0.15)
    readonly property string font: "Adwaita Sans"

    // ---- state -------------------------------------------------------------
    // Tab order, as read: Cancel, Share, view switcher, grid
    readonly property var stops: ["cancel", "share", "switcher", "grid"]
    property string focusArea: "grid"
    property int page: monitors.length > 0 || windows.length === 0 ? 0 : 1   // 0 Monitors, 1 Windows
    property var selected: [0, 0]

    readonly property var items: page === 0 ? monitors : windows
    readonly property int columns: page === 0 ? 2 : 3
    readonly property int sel: Math.min(selected[page], Math.max(0, items.length - 1))

    function setSel(i) {
        const s = selected.slice();
        s[page] = i;
        selected = s;
    }

    function cycleFocus(step) {
        const i = stops.indexOf(focusArea);
        focusArea = stops[(i + step + stops.length) % stops.length];
    }

    function switchPage() {
        page = 1 - page;
    }

    function share() {
        if (items.length === 0)
            return;
        const it = items[sel];
        root.finish(page === 0 ? "Monitor: " + it.name : "Window: " + it.id);
    }

    function moveGrid(dx, dy) {
        const n = items.length;
        if (n === 0) {
            if (dy < 0)
                focusArea = "switcher";
            return;
        }
        let i = sel;
        if (dx !== 0) {
            i = Math.max(0, Math.min(n - 1, i + dx));
        } else if (dy < 0) {
            if (i < columns) {
                focusArea = "switcher";
                return;
            }
            i -= columns;
        } else if (dy > 0) {
            if (i + columns < n)
                i += columns;
            else if (Math.floor(i / columns) < Math.floor((n - 1) / columns))
                i = n - 1;   // ragged last row
        }
        setSel(i);
    }

    function move(dx, dy) {
        switch (focusArea) {
        case "grid":
            moveGrid(dx, dy);
            break;
        case "switcher":
            if (dx !== 0)
                page = dx < 0 ? 0 : 1;
            else if (dy > 0)
                focusArea = "grid";
            else
                focusArea = "share";
            break;
        case "cancel":
        case "share":
            if (dx < 0)
                focusArea = "cancel";
            else if (dx > 0)
                focusArea = "share";
            else if (dy > 0)
                focusArea = "switcher";
            break;
        }
    }

    function activate() {
        switch (focusArea) {
        case "cancel":
            root.finish("");
            break;
        case "switcher":
            focusArea = "grid";
            break;
        default:
            share();
        }
    }

    function screenFor(name) {
        return Quickshell.screens.find(s => s.name === name) ?? null;
    }

    function iconFor(appId) {
        const entry = DesktopEntries.heuristicLookup(appId);
        return Quickshell.iconPath(entry?.icon ?? appId, "application-x-executable");
    }

    function appName(appId) {
        return DesktopEntries.heuristicLookup(appId)?.name ?? appId;
    }

    // ---- UI ----------------------------------------------------------------
    PanelWindow {
        id: win

        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Qt.rgba(0, 0, 0, 0.45)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "sharepicker"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Item {
            id: keys
            anchors.fill: parent
            focus: true

            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier;
                switch (event.key) {
                case Qt.Key_Tab:
                    ctrl ? root.switchPage() : root.cycleFocus(event.modifiers & Qt.ShiftModifier ? -1 : 1);
                    break;
                case Qt.Key_Backtab:
                    ctrl ? root.switchPage() : root.cycleFocus(-1);
                    break;
                case Qt.Key_H: case Qt.Key_Left:  root.move(-1, 0); break;
                case Qt.Key_L: case Qt.Key_Right: root.move(1, 0); break;
                case Qt.Key_K: case Qt.Key_Up:    root.move(0, -1); break;
                case Qt.Key_J: case Qt.Key_Down:  root.move(0, 1); break;
                case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
                    root.activate();
                    break;
                case Qt.Key_Escape: case Qt.Key_Q:
                    root.finish("");
                    break;
                default:
                    return;
                }
                event.accepted = true;
            }
        }

        // Dialog
        Rectangle {
            id: dialog
            anchors.centerIn: parent
            width: 780
            height: column.implicitHeight
            radius: 15
            color: root.dialogBg
            border.width: 1
            border.color: root.border

            Column {
                id: column
                width: parent.width

                // Header bar: Cancel · title · Share
                Item {
                    width: parent.width
                    height: 56

                    AdwButton {
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        text: "Cancel"
                        focused: root.focusArea === "cancel"
                        onClicked: root.finish("")
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 1
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Screen Share"
                            color: root.fg
                            font { family: root.font; pixelSize: 15; weight: Font.Bold }
                        }
                    }

                    AdwButton {
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        text: "Share"
                        suggested: true
                        enabled: root.items.length > 0
                        focused: root.focusArea === "share"
                        onClicked: root.share()
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "An application wants to share your screen. Choose what you'd like to share."
                    color: root.dimFg
                    wrapMode: Text.WordWrap
                    font { family: root.font; pixelSize: 13 }
                }

                Item { width: 1; height: 14 }

                // View switcher (linked toggle buttons)
                Item {
                    width: parent.width
                    height: 36

                    Rectangle {
                        id: switcherRing
                        anchors { fill: switcher; margins: -3 }
                        radius: 12
                        color: "transparent"
                        border.width: 2
                        border.color: root.focusRing
                        visible: root.focusArea === "switcher"
                    }

                    Rectangle {
                        id: switcher
                        anchors.centerIn: parent
                        width: 300
                        height: 34
                        radius: 9
                        color: root.buttonBg

                        Row {
                            anchors { fill: parent; margins: 3 }
                            Repeater {
                                model: [
                                    { label: "Monitors", icon: "video-display-symbolic", count: root.monitors.length },
                                    { label: "Windows", icon: "focus-windows-symbolic", count: root.windows.length }
                                ]
                                Rectangle {
                                    required property var modelData
                                    required property int index
                                    readonly property bool active: root.page === index
                                    width: parent.width / 2
                                    height: parent.height
                                    radius: 6
                                    color: active ? (root.dark ? Qt.rgba(1, 1, 1, 0.15) : "#ffffff") : segMouse.containsMouse ? Qt.alpha(root.fg, 0.07) : "transparent"

                                    MouseArea {
                                        id: segMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.page = index
                                    }

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 8
                                        IconImage {
                                            anchors.verticalCenter: parent.verticalCenter
                                            implicitSize: 16
                                            source: Quickshell.iconPath(modelData.icon, true)
                                            visible: source != ""
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.label
                                            color: root.fg
                                            font { family: root.font; pixelSize: 13; weight: active ? Font.Bold : Font.Normal }
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.count
                                            color: root.dimFg
                                            font { family: root.font; pixelSize: 12 }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Item { width: 1; height: 16 }

                // Grid of tiles, scrolled to keep the selection in view
                Rectangle {
                    id: view
                    x: 16
                    width: parent.width - 32
                    readonly property real tileW: (width - 2 * pad - (root.columns - 1) * grid.spacing) / root.columns
                    readonly property real thumbH: tileW * (root.page === 0 ? 9 / 16 : 10 / 16)
                    readonly property real rowH: thumbH + 40
                    readonly property int pad: 14
                    height: root.items.length === 0 ? 160 : Math.min(grid.implicitHeight + 2 * pad, 2.5 * (rowH + grid.spacing) + pad)
                    radius: 12
                    color: root.viewBg
                    clip: true

                    Text {
                        anchors.centerIn: parent
                        visible: root.items.length === 0
                        text: root.page === 0 ? "No monitors" : "No windows"
                        color: root.dimFg
                        font { family: root.font; pixelSize: 14 }
                    }

                    Flickable {
                        id: flick
                        anchors { fill: parent; margins: view.pad }
                        contentHeight: grid.implicitHeight
                        // Wheel/touchpad scrolling; no drag, so clicks stay clicks
                        interactive: false
                        boundsBehavior: Flickable.StopAtBounds

                        WheelHandler {
                            target: null
                            onWheel: event => {
                                const max = Math.max(0, flick.contentHeight - flick.height);
                                flick.contentY = Math.max(0, Math.min(max, flick.contentY - event.angleDelta.y));
                            }
                        }

                        readonly property real selY: Math.floor(root.sel / root.columns) * (view.rowH + grid.spacing)
                        onSelYChanged: ensureVisible()
                        onHeightChanged: ensureVisible()
                        function ensureVisible() {
                            if (selY < contentY)
                                contentY = selY;
                            else if (selY + view.rowH > contentY + height)
                                contentY = Math.max(0, selY + view.rowH - height + 4);
                        }
                        Behavior on contentY { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        Grid {
                            id: grid
                            columns: root.columns
                            spacing: 14

                            Repeater {
                                model: root.items.length
                                Tile {
                                    required property int index
                                    readonly property var item: root.items[index]
                                    width: view.tileW
                                    thumbH: view.thumbH
                                    selected: root.sel === index
                                    ringed: selected && root.focusArea === "grid"
                                    onClicked: {
                                        root.setSel(index);
                                        root.focusArea = "grid";
                                    }
                                    onDoubleClicked: {
                                        root.setSel(index);
                                        root.share();
                                    }
                                    source: root.page === 0 ? root.screenFor(item.name) : null
                                    image: root.page === 1 && item.thumb ? "file://" + item.thumb : ""
                                    icon: root.page === 0 ? Quickshell.iconPath("video-display", true) : root.iconFor(item.appId)
                                    label: root.page === 0 ? item.name : (item.title || root.appName(item.appId))
                                    sublabel: root.page === 0 ? item.description : root.appName(item.appId)
                                }
                            }
                        }
                    }
                }

                // Key hints
                Item {
                    width: parent.width
                    height: 48
                    Row {
                        anchors.centerIn: parent
                        spacing: 18
                        Repeater {
                            model: [
                                ["hjkl", "move"], ["Tab", "focus"], ["Ctrl+Tab", "monitors/windows"],
                                ["Enter", "share"], ["Esc", "cancel"]
                            ]
                            Row {
                                required property var modelData
                                spacing: 6
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: keyText.implicitWidth + 12
                                    height: 20
                                    radius: 5
                                    color: root.buttonBg
                                    Text {
                                        id: keyText
                                        anchors.centerIn: parent
                                        text: modelData[0]
                                        color: root.fg
                                        font { family: root.font; pixelSize: 11; weight: Font.DemiBold }
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData[1]
                                    color: root.dimFg
                                    font { family: root.font; pixelSize: 12 }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- components --------------------------------------------------------
    component AdwButton: Item {
        id: btn
        property string text
        property bool suggested: false
        property bool focused: false
        implicitWidth: Math.max(80, label.implicitWidth + 32)
        implicitHeight: 34
        opacity: enabled ? 1 : 0.5

        Rectangle {
            anchors { fill: parent; margins: -3 }
            radius: 9
            color: "transparent"
            border.width: 2
            border.color: root.focusRing
            visible: btn.focused
        }
        signal clicked

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: btn.suggested ? (btnMouse.pressed ? Qt.darker(root.accent, 1.15) : btnMouse.containsMouse ? Qt.lighter(root.accent, 1.1) : root.accent)
                                 : (btnMouse.pressed ? Qt.alpha(root.fg, 0.25) : btnMouse.containsMouse ? Qt.alpha(root.fg, 0.15) : root.buttonBg)
        }
        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: btn.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
        Text {
            id: label
            anchors.centerIn: parent
            text: btn.text
            color: btn.suggested ? root.accentFg : root.fg
            font { family: root.font; pixelSize: 13; weight: Font.Bold }
        }
    }

    component Tile: Item {
        id: tile
        signal clicked
        signal doubleClicked
        property real thumbH: 120
        property bool selected: false
        property bool ringed: false
        property var source: null     // screen for ScreencopyView
        property string image         // or a pre-captured image
        readonly property bool hasThumb: shot.hasContent || pic.status === Image.Ready
        property string icon
        property string label
        property string sublabel
        height: thumbH + 40

        Rectangle {
            anchors { fill: frame; margins: -4 }
            radius: 15
            color: "transparent"
            border.width: 2
            border.color: root.focusRing
            visible: tile.ringed
        }

        Rectangle {
            id: frame
            width: parent.width
            height: tile.thumbH
            radius: 11
            color: tile.selected ? Qt.alpha(root.accent, 0.18) : tileMouse.containsMouse ? Qt.alpha(root.fg, root.dark ? 0.13 : 0.09) : root.cardBg
            Behavior on color { ColorAnimation { duration: 120 } }
            border.width: tile.selected ? 3 : 0
            border.color: root.accent

            ScreencopyView {
                id: shot
                anchors.centerIn: parent
                readonly property real ar: sourceSize.height > 0 ? sourceSize.width / sourceSize.height : 16 / 9
                width: Math.min(frame.width - 20, (frame.height - 20) * ar)
                height: width / ar
                captureSource: tile.source
                live: false
                paintCursor: false
                visible: hasContent
            }

            Image {
                id: pic
                anchors.centerIn: parent
                readonly property real ar: implicitHeight > 0 ? implicitWidth / implicitHeight : 16 / 9
                width: Math.min(frame.width - 20, (frame.height - 20) * ar)
                height: width / ar
                source: tile.image
                asynchronous: true
                cache: false
                smooth: true
                mipmap: true
                visible: status === Image.Ready
            }

            IconImage {
                anchors.centerIn: parent
                implicitSize: Math.min(64, frame.height * 0.5)
                source: tile.icon
                visible: !tile.hasThumb
            }

            // App icon badge over the thumbnail
            IconImage {
                anchors { left: parent.left; bottom: parent.bottom; margins: 10 }
                implicitSize: 28
                source: tile.icon
                visible: tile.hasThumb && root.page === 1
            }

            Rectangle {
                anchors { right: parent.right; top: parent.top; margins: 8 }
                width: 22; height: 22; radius: 11
                color: root.accent
                visible: tile.selected
                Text {
                    anchors.centerIn: parent
                    text: "✓"
                    color: root.accentFg
                    font { family: root.font; pixelSize: 13; weight: Font.Bold }
                }
            }
        }

        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.clicked()
            onDoubleClicked: tile.doubleClicked()
        }

        Column {
            anchors { top: frame.bottom; topMargin: 6; left: parent.left; right: parent.right }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: tile.label
                elide: Text.ElideRight
                color: root.fg
                font { family: root.font; pixelSize: 13; weight: tile.selected ? Font.Bold : Font.Normal }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: tile.sublabel
                elide: Text.ElideRight
                color: root.dimFg
                visible: text !== "" && text !== tile.label
                font { family: root.font; pixelSize: 11 }
            }
        }
    }
}
