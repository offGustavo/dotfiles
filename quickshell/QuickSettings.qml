import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs
import qs.components
import qs.services

// GNOME-style quick settings + notifications popover ("collapsible"
// mockup: only one of the two groups is expanded at a time).
//
//   qs ipc call panel toggle | notifications
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property bool active: Panel.open && Panel.screen === (modelData?.name ?? "")

    visible: active || popover.opacity > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-panel"
    WlrLayershell.keyboardFocus: active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // ── services ──────────────────────────────────────────
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var battery: UPower.displayDevice
    readonly property bool laptop: battery?.isLaptopBattery ?? false

    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDev: Networking.devices.values.find(d => d.type === DeviceType.Wired) ?? null
    readonly property var wifiNet: wifiDev?.networks.values.find(n => n.connected) ?? null
    readonly property var wifiList: (wifiDev?.networks.values ?? []).slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)).slice(0, 8)

    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btOn: btAdapter?.enabled ?? false
    readonly property var btDevices: Bluetooth.devices.values.filter(d => d.paired || d.connected)
    readonly property var btConnected: btDevices.filter(d => d.connected)
    // discovered while the menu is open, not paired yet (named ones only)
    readonly property var btNew: Bluetooth.devices.values.filter(d => !d.paired && !d.connected && d.deviceName !== "" && !/^([0-9A-F]{2}[-:]){5}[0-9A-F]{2}$/i.test(d.name)).slice(0, 6)

    // secured network waiting for a password (inline prompt in the Wi-Fi menu)
    property var pskNetwork: null

    readonly property var profileNames: ["Power Saver", "Balanced", "Performance"]
    readonly property var profileIcons: ["󰌪", "󰾅", "󰓅"]

    PwObjectTracker {
        objects: win.sinks
    }

    // scan for networks only while the Wi-Fi menu is open
    Binding {
        when: win.wifiDev !== null
        target: win.wifiDev
        property: "scannerEnabled"
        value: win.active && Panel.submenu === "wifi"
    }

    // discover new devices only while the Bluetooth menu is open
    Binding {
        when: win.btAdapter !== null && win.btOn
        target: win.btAdapter
        property: "discovering"
        value: win.active && Panel.submenu === "bluetooth"
    }

    Connections {
        target: Panel
        function onSubmenuChanged() { win.pskNetwork = null; }
        function onOpenChanged() { win.pskNetwork = null; }
    }

    function btIcon(d) {
        const i = d.icon ?? "";
        return i.includes("audio") || i.includes("head") ? "󰋋" : i.includes("mouse") ? "󰍽" : i.includes("keyboard") ? "󰌌" : i.includes("phone") ? "󰏲" : "󰂯";
    }

    function btClick(d) {
        if (d.connected) {
            d.disconnect();
        } else if (!d.paired) {
            d.trusted = true;
            d.pair();
        } else {
            d.connect();
        }
    }

    function strength(s) {
        return s > 1 ? s / 100 : s;
    }

    function wifiIcon(s) {
        const i = ["󰤟", "󰤢", "󰤥", "󰤨"];
        return i[Math.min(3, Math.floor(strength(s) * 4))];
    }

    function volumeIcon() {
        const v = sink?.audio?.volume ?? 0;
        const name = ((sink?.description ?? "") + (sink?.name ?? "")).toLowerCase();
        if (sink?.audio?.muted)
            return "󰝟";
        if (name.includes("headphone") || name.includes("headset") || name.includes("bluez"))
            return "󰋋";
        return v < 0.34 ? "󰕿" : v < 0.67 ? "󰖀" : "󰕾";
    }

    function run(cmd) {
        Panel.close();
        Theme.run(cmd);
    }

    function connectWifi(n) {
        if (n.connected)
            n.disconnect();
        else if (!n.known && n.security !== WifiSecurityType.Open)
            pskNetwork = pskNetwork === n ? null : n; // ask for the password
        else
            n.connect();
    }

    // Toggles shared by the grid (expanded) and the icon row (collapsed).
    readonly property var toggles: [
        wifiDev ? {
            key: "wifi",
            icon: Networking.wifiEnabled ? (wifiNet ? wifiIcon(wifiNet.signalStrength) : "󰤯") : "󰤮",
            title: "Wi-Fi",
            subtitle: Networking.wifiEnabled ? (wifiNet?.name ?? "") : "",
            active: Networking.wifiEnabled,
            menu: true
        } : {
            key: "wired",
            icon: "󰈀",
            title: "Wired",
            subtitle: wiredDev?.connected ? "Connected" : "Disconnected",
            active: wiredDev?.connected ?? false,
            menu: false
        },
        {
            key: "bluetooth",
            icon: btOn ? (btConnected.length ? "󰂱" : "󰂯") : "󰂲",
            title: "Bluetooth",
            subtitle: !btOn ? "" : btConnected.length === 1 ? btConnected[0].name : btConnected.length > 1 ? btConnected.length + " Connected" : "",
            active: btOn,
            menu: btAdapter !== null
        },
        {
            key: "power",
            icon: profileIcons[PowerProfiles.profile] ?? "󰾅",
            title: "Power Mode",
            subtitle: profileNames[PowerProfiles.profile] ?? "",
            active: PowerProfiles.profile !== PowerProfile.Balanced,
            menu: true
        },
        {
            key: "night",
            icon: "󰖔",
            title: "Night Light",
            subtitle: "",
            active: Panel.nightLight,
            menu: false
        },
        {
            key: "dark",
            icon: "󰔎",
            title: "Dark Style",
            subtitle: "",
            active: Panel.darkStyle,
            menu: false
        },
        {
            key: "airplane",
            icon: "󰀝",
            title: "Airplane Mode",
            subtitle: "",
            active: Panel.airplane,
            menu: false
        }
    ]

    // toggles shown before the open submenu: everything up to the end of
    // the row holding the toggle that owns it (all of them when none is)
    readonly property int toggleSplit: {
        const i = toggles.findIndex(t => t.key === Panel.submenu);
        return i < 0 ? toggles.length : Math.min(toggles.length, (Math.floor(i / 2) + 1) * 2);
    }

    function toggle(key) {
        switch (key) {
        case "wifi":
            Networking.wifiEnabled = !Networking.wifiEnabled;
            break;
        case "wired":
            run("env XDG_CURRENT_DESKTOP=GNOME gnome-control-center network");
            break;
        case "bluetooth":
            if (btAdapter)
                btAdapter.enabled = !btAdapter.enabled;
            break;
        case "power":
            Panel.toggleSubmenu("power");
            break;
        case "night":
            Panel.setNightLight(!Panel.nightLight);
            break;
        case "dark":
            Panel.toggleDarkStyle();
            break;
        case "airplane":
            Panel.setAirplane(!Panel.airplane);
            break;
        }
    }

    // ── click outside / Escape closes ─────────────────────
    MouseArea {
        anchors.fill: parent
        onClicked: Panel.close()
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (Panel.submenu !== "")
                Panel.submenu = "";
            else
                Panel.close();
        }
    }

    // ── popover ───────────────────────────────────────────
    Rectangle {
        id: popover

        readonly property int pad: 18
        readonly property real maxHeight: win.height - y - 8

        // centred under the bar icon that opened it, kept on screen
        x: Panel.anchorX < 0 ? win.width - width - 8 : Math.max(8, Math.min(win.width - width - 8, Panel.anchorX - width / 2))
        y: Theme.barHeight + 6
        width: 400
        height: Math.min(content.implicitHeight, maxHeight)
        radius: 28
        color: Theme.bg
        border.width: 1
        border.color: Qt.alpha(Theme.overlay, 0.06)
        clip: true

        opacity: win.active ? 1 : 0
        scale: win.active ? 1 : 0.94
        // drop down from the bar while opening
        transform: Translate {
            y: win.active ? 0 : -12
            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }
        transformOrigin: Panel.anchorX < 0 ? Item.TopRight : Item.Top
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        // submenus animate their own height: don't chase it (that lags)
        Behavior on height {
            enabled: !submenuAnim.running
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        Timer {
            id: submenuAnim
            interval: 300
        }

        Connections {
            target: Panel
            function onSubmenuChanged() { submenuAnim.restart(); }
        }
        // slide over when another bar icon is clicked while open
        Behavior on x {
            enabled: win.active && popover.opacity === 1
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        // swallow clicks so they don't reach the close area
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: content
            width: parent.width

            // ═════════════ quick settings ═════════════
            Item {
                id: top
                width: parent.width
                implicitHeight: topCol.implicitHeight + popover.pad * 2

                Column {
                    id: topCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: popover.pad }
                    spacing: 14

                    // header: battery + system buttons
                    Item {
                        width: parent.width
                        height: 40

                        Rectangle {
                            visible: win.laptop
                            anchors.verticalCenter: parent.verticalCenter
                            height: 40
                            width: batRow.implicitWidth + 28
                            radius: 20
                            color: batMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                            Row {
                                id: batRow
                                anchors.centerIn: parent
                                spacing: 8

                                Text {
                                    readonly property int pct: Math.round((win.battery?.percentage ?? 0) * 100)
                                    readonly property bool charging: win.battery?.state === UPowerDeviceState.Charging || win.battery?.state === UPowerDeviceState.FullyCharged
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: charging ? "󰂄" : ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"][Math.min(9, Math.floor(pct / 10))]
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 16
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Math.round((win.battery?.percentage ?? 0) * 100) + "%"
                                    color: Theme.fg
                                    font.family: Theme.uiFont
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                }
                            }

                            MouseArea {
                                id: batMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.run("env XDG_CURRENT_DESKTOP=GNOME gnome-control-center power")
                            }
                        }

                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 12

                            CircleButton {
                                icon: "󰹑"
                                tooltip: "Screenshot"
                                onClicked: {
                                    Panel.close();
                                    screenshotDelay.start();
                                }
                            }
                            CircleButton {
                                icon: ""
                                tooltip: "Settings"
                                onClicked: win.run("env XDG_CURRENT_DESKTOP=GNOME gnome-control-center")
                            }
                            CircleButton {
                                icon: ""
                                tooltip: "Lock"
                                onClicked: win.run("hyprlock")
                            }
                            CircleButton {
                                icon: ""
                                tooltip: "Power Off / Log Out"
                                active: Panel.submenu === "session"
                                onClicked: Panel.toggleSubmenu("session")
                            }
                        }
                    }

                    // power off / log out menu (GNOME-style, under the header)
                    SubMenu {
                        width: parent.width
                        open: Panel.submenu === "session"
                        icon: ""
                        title: "Power Off"

                        MenuItem {
                            icon: "󰒲"
                            text: "Suspend"
                            onClicked: win.run("systemctl suspend")
                        }
                        MenuItem {
                            icon: "󰜉"
                            text: "Restart…"
                            onClicked: win.run("systemctl reboot")
                        }
                        MenuItem {
                            icon: ""
                            text: "Power Off…"
                            onClicked: win.run("systemctl poweroff")
                        }
                        MenuItem { separator: true }
                        MenuItem {
                            icon: "󰍃"
                            text: "Log Out"
                            onClicked: win.run("niri msg action quit --skip-confirmation")
                        }
                    }

                    // ── expanded: sliders + toggle grid ──
                    Column {
                        visible: !Panel.notifsExpanded
                        width: parent.width
                        spacing: 10

                        QsSlider {
                            width: parent.width
                            visible: win.sink !== null
                            icon: win.volumeIcon()
                            value: win.sink?.audio?.volume ?? 0
                            muted: win.sink?.audio?.muted ?? false
                            hasMenu: true
                            menuOpen: Panel.submenu === "audio"
                            onMoved: v => {
                                if (win.sink?.audio) {
                                    win.sink.audio.muted = false;
                                    win.sink.audio.volume = v;
                                }
                            }
                            onIconClicked: if (win.sink?.audio) win.sink.audio.muted = !win.sink.audio.muted
                            onMenuRequested: Panel.toggleSubmenu("audio")
                        }

                        SubMenu {
                            width: parent.width
                            open: Panel.submenu === "audio"
                            icon: "󰓃"
                            title: "Sound Output"

                            Repeater {
                                model: win.sinks

                                MenuItem {
                                    required property var modelData
                                    icon: (modelData.description + modelData.name).toLowerCase().match(/headphone|headset|bluez/) ? "󰋋" : (modelData.name.includes("hdmi") ? "󰡁" : "󰓃")
                                    text: modelData.description || modelData.nickname || modelData.name
                                    checked: modelData === win.sink
                                    onClicked: Pipewire.preferredDefaultAudioSink = modelData
                                }
                            }
                            MenuItem { separator: true }
                            MenuItem {
                                icon: ""
                                text: "Sound Settings"
                                onClicked: win.run("flatpak run com.saivert.pwvucontrol")
                            }
                        }

                        QsSlider {
                            width: parent.width
                            visible: Panel.hasBacklight
                            icon: "󰃠"
                            value: Panel.brightness
                            onMoved: v => Panel.setBrightness(v)
                        }

                        Item { width: 1; height: 2 }

                        // GNOME-style: the open toggle's menu goes right under
                        // its row, so the grid is split after that row
                        Grid {
                            id: grid
                            width: parent.width
                            columns: 2
                            spacing: 10

                            Repeater {
                                model: win.toggles.slice(0, win.toggleSplit)
                                delegate: toggleDelegate
                            }
                        }
                        // Wi-Fi
                        SubMenu {
                            width: parent.width
                            open: Panel.submenu === "wifi"
                            icon: "󰖩"
                            title: "Wi-Fi"
                            active: Networking.wifiEnabled

                            Repeater {
                                model: Networking.wifiEnabled ? win.wifiList : []

                                Column {
                                    id: netRow
                                    required property var modelData
                                    width: parent.width

                                    MenuItem {
                                        icon: win.wifiIcon(netRow.modelData.signalStrength)
                                        text: netRow.modelData.name
                                        detail: netRow.modelData.stateChanging ? "…" : netRow.modelData.security !== WifiSecurityType.Open ? "" : ""
                                        checked: netRow.modelData.connected
                                        onClicked: win.connectWifi(netRow.modelData)
                                    }

                                    // password prompt
                                    Rectangle {
                                        visible: win.pskNetwork === netRow.modelData
                                        width: parent.width
                                        height: visible ? 40 : 0
                                        radius: 10
                                        color: Theme.bg
                                        border.width: 1
                                        border.color: psk.activeFocus ? Theme.accent : Theme.surfaceAlt

                                        TextInput {
                                            id: psk
                                            anchors { left: parent.left; right: connectBtn.left; leftMargin: 12; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                            echoMode: TextInput.Password
                                            color: Theme.fg
                                            font.family: Theme.uiFont
                                            font.pixelSize: 13
                                            clip: true
                                            onVisibleChanged: {
                                                text = "";
                                                if (visible)
                                                    forceActiveFocus();
                                            }
                                            onAccepted: connectBtn.submit()
                                            Keys.onEscapePressed: win.pskNetwork = null

                                            Text {
                                                visible: psk.text === ""
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: "Password"
                                                color: Theme.fgDark
                                                font: psk.font
                                            }
                                        }

                                        Rectangle {
                                            id: connectBtn
                                            anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
                                            width: connectText.implicitWidth + 20
                                            height: 30
                                            radius: 8
                                            color: connectMouse.containsMouse ? Qt.lighter(Theme.accent, 1.12) : Theme.accent

                                            function submit() {
                                                if (psk.text === "" || !win.pskNetwork)
                                                    return;
                                                win.pskNetwork.connectWithPsk(psk.text);
                                                win.pskNetwork = null;
                                            }

                                            Text {
                                                id: connectText
                                                anchors.centerIn: parent
                                                text: "Connect"
                                                color: Theme.accentFg
                                                font.family: Theme.uiFont
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                            }

                                            MouseArea {
                                                id: connectMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: connectBtn.submit()
                                            }
                                        }
                                    }
                                }
                            }
                            MenuItem {
                                visible: !Networking.wifiEnabled
                                icon: "󰤮"
                                text: "Wi-Fi is off"
                                onClicked: Networking.wifiEnabled = true
                            }
                            MenuItem { separator: true }
                            MenuItem {
                                icon: ""
                                text: "Wi-Fi Settings"
                                onClicked: win.run("env XDG_CURRENT_DESKTOP=GNOME gnome-control-center wifi")
                            }
                        }

                        // Bluetooth
                        SubMenu {
                            width: parent.width
                            open: Panel.submenu === "bluetooth"
                            icon: "󰂯"
                            title: "Bluetooth"
                            active: win.btOn

                            Repeater {
                                model: win.btOn ? win.btDevices : []

                                MenuItem {
                                    required property var modelData
                                    icon: win.btIcon(modelData)
                                    text: modelData.name
                                    detail: modelData.state === BluetoothDeviceState.Connecting ? "…" : modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""
                                    checked: modelData.connected
                                    onClicked: win.btClick(modelData)
                                }
                            }

                            // new devices found by the scan
                            MenuItem {
                                visible: win.btOn
                                separator: true
                            }
                            Text {
                                visible: win.btOn
                                leftPadding: 10
                                topPadding: 2
                                bottomPadding: 4
                                text: win.btAdapter?.discovering ? "Searching for devices…" : "Other devices"
                                color: Theme.fgDark
                                font.family: Theme.uiFont
                                font.pixelSize: 12
                            }
                            Repeater {
                                model: win.btOn ? win.btNew : []

                                MenuItem {
                                    required property var modelData
                                    icon: win.btIcon(modelData)
                                    text: modelData.name
                                    detail: modelData.pairing ? "Pairing…" : "Pair"
                                    onClicked: win.btClick(modelData)
                                }
                            }
                            MenuItem {
                                visible: !win.btOn || win.btDevices.length === 0
                                icon: "󰂲"
                                text: win.btOn ? "No paired devices" : "Bluetooth is off"
                                onClicked: if (win.btAdapter) win.btAdapter.enabled = true
                            }
                            MenuItem { separator: true }
                            MenuItem {
                                icon: ""
                                text: "Bluetooth Settings"
                                onClicked: win.run("adw-bluetooth")
                            }
                        }

                        // Power mode
                        SubMenu {
                            width: parent.width
                            open: Panel.submenu === "power"
                            icon: win.profileIcons[PowerProfiles.profile] ?? "󰾅"
                            title: "Power Mode"
                            active: PowerProfiles.profile !== PowerProfile.Balanced

                            Repeater {
                                model: PowerProfiles.hasPerformanceProfile ? [2, 1, 0] : [1, 0]

                                MenuItem {
                                    required property int modelData
                                    icon: win.profileIcons[modelData]
                                    text: win.profileNames[modelData]
                                    checked: PowerProfiles.profile === modelData
                                    onClicked: PowerProfiles.profile = modelData
                                }
                            }
                        }

                        Grid {
                            visible: win.toggleSplit < win.toggles.length
                            width: parent.width
                            columns: 2
                            spacing: 10

                            Repeater {
                                model: win.toggles.slice(win.toggleSplit)
                                delegate: toggleDelegate
                            }
                        }

                        Component {
                            id: toggleDelegate

                            QuickToggle {
                                required property var modelData
                                width: (grid.width - grid.spacing) / 2
                                icon: modelData.icon
                                title: modelData.title
                                subtitle: modelData.subtitle
                                active: modelData.active
                                hasMenu: modelData.menu
                                menuOpen: Panel.submenu === modelData.key
                                onToggled: win.toggle(modelData.key)
                                onMenuRequested: Panel.toggleSubmenu(modelData.key)
                            }
                        }
                    }

                    // ── collapsed: round toggles only ──
                    Row {
                        visible: Panel.notifsExpanded
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: (parent.width - win.toggles.length * 52) / Math.max(1, win.toggles.length - 1)

                        Repeater {
                            model: win.toggles

                            CircleButton {
                                required property var modelData
                                size: 52
                                iconSize: 18
                                icon: modelData.icon
                                active: modelData.active
                                tooltip: modelData.title + (modelData.subtitle ? ": " + modelData.subtitle : "")
                                onClicked: {
                                    if (modelData.key === "power") {
                                        Panel.notifsExpanded = false;
                                        Panel.submenu = "power";
                                    } else {
                                        win.toggle(modelData.key);
                                    }
                                }
                            }
                        }
                    }

                    MediaCard {
                        width: parent.width
                    }

                    // expand quick settings again
                    Item {
                        visible: Panel.notifsExpanded
                        width: parent.width
                        height: 18

                        Text {
                            anchors.centerIn: parent
                            text: ""
                            color: chevronMouse.containsMouse ? Theme.fg : Theme.fgDark
                            font.family: Theme.font
                            font.pixelSize: 16
                        }

                        MouseArea {
                            id: chevronMouse
                            anchors.fill: parent
                            anchors.margins: -6
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Panel.notifsExpanded = false
                        }
                    }
                }
            }

            // ═════════════ notifications ═════════════
            Rectangle {
                id: notifSection
                width: parent.width
                implicitHeight: nCol.implicitHeight + 32
                color: Theme.bgHighlight
                bottomLeftRadius: popover.radius
                bottomRightRadius: popover.radius

                Column {
                    id: nCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                    spacing: 10

                    // header (notifications expanded, or nothing to show)
                    Item {
                        visible: Panel.notifsExpanded || Notifs.count === 0
                        width: parent.width
                        height: 32

                        Text {
                            anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                            text: Notifs.count === 0 ? "No Notifications" : "Notifications"
                            color: Notifs.count === 0 ? Theme.fgDark : Theme.fg
                            font.family: Theme.uiFont
                            font.pixelSize: 14
                            font.weight: Font.Bold
                        }

                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 8

                            // Do Not Disturb switch
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: dndRow.implicitWidth + 24
                                height: 32
                                radius: 16
                                color: dndMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                                Row {
                                    id: dndRow
                                    anchors.centerIn: parent
                                    spacing: 8

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Do Not Disturb"
                                        color: Theme.fg
                                        font.family: Theme.uiFont
                                        font.pixelSize: 12
                                    }

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 34
                                        height: 18
                                        radius: 9
                                        color: Notifs.dnd ? Theme.accent : Theme.surfaceAlt
                                        Behavior on color { ColorAnimation { duration: 120 } }

                                        Rectangle {
                                            width: 14
                                            height: 14
                                            radius: 7
                                            y: 2
                                            x: Notifs.dnd ? parent.width - width - 2 : 2
                                            color: Theme.accentFg
                                            Behavior on x { NumberAnimation { duration: 120 } }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: dndMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Notifs.dnd = !Notifs.dnd
                                }
                            }

                            Rectangle {
                                visible: Notifs.count > 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: clearText.implicitWidth + 24
                                height: 32
                                radius: 16
                                color: clearMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                                Text {
                                    id: clearText
                                    anchors.centerIn: parent
                                    text: "Clear"
                                    color: Theme.fg
                                    font.family: Theme.uiFont
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }

                                MouseArea {
                                    id: clearMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Notifs.clearAll();
                                        Panel.notifsExpanded = false;
                                    }
                                }
                            }
                        }
                    }

                    // quick settings expanded: newest notification + "N more"
                    NotifCard {
                        visible: !Panel.notifsExpanded && Notifs.count > 0
                        width: parent.width
                        notif: Notifs.list[0] ?? null
                    }

                    Rectangle {
                        visible: !Panel.notifsExpanded && Notifs.count > 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: moreRow.implicitWidth + 32
                        height: 34
                        radius: 17
                        color: moreMouse.containsMouse ? Theme.surfaceAlt : Theme.surfaceHover

                        Row {
                            id: moreRow
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Notifs.count > 1 ? (Notifs.count - 1) + " More Notification" + (Notifs.count > 2 ? "s" : "") : "Notifications"
                                color: Theme.fg
                                font.family: Theme.uiFont
                                font.pixelSize: 13
                                font.weight: Font.Bold
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: ""
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 10
                            }
                        }

                        MouseArea {
                            id: moreMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Panel.submenu = "";
                                Panel.notifsExpanded = true;
                            }
                        }
                    }

                    // notifications expanded: the whole list
                    Flickable {
                        id: flick
                        visible: Panel.notifsExpanded && Notifs.count > 0
                        width: parent.width
                        height: Math.min(contentHeight, popover.maxHeight - top.height - 32 - 32 - 10)
                        contentHeight: list.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: list
                            width: flick.width
                            spacing: 10

                            Repeater {
                                model: ScriptModel {
                                    values: Notifs.list
                                }

                                NotifCard {
                                    required property var modelData
                                    width: list.width
                                    notif: modelData
                                    baseColor: Theme.surface
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Timer {
        id: screenshotDelay
        interval: 250
        onTriggered: Theme.run("niri msg action screenshot")
    }

    // back to the default view when there is nothing left to list
    Connections {
        target: Notifs
        function onCountChanged() {
            if (Notifs.count === 0)
                Panel.notifsExpanded = false;
        }
    }
}
