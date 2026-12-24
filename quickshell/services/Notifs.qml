pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification daemon (replaces swaync): owns org.freedesktop.Notifications,
// keeps the history shown in the quick settings popover and the list of
// on-screen popups.
Singleton {
    id: root

    property bool dnd: false
    // newest first
    readonly property var list: server.trackedNotifications.values.slice().reverse()
    readonly property int count: list.length

    // [{ n: Notification, until: ms timestamp (0 = until dismissed) }]
    property var popups: []
    property bool popupsHovered: false

    // arrival time per notification id (Notification has no timestamp)
    property var times: ({})
    property date now: new Date()

    readonly property int defaultTimeout: 5000

    function dismiss(n) {
        n.dismiss();
    }

    function clearAll() {
        for (const n of list.slice())
            n.dismiss();
        popups = [];
    }

    // Run the default action (if any) and close, like clicking a GNOME
    // notification. invoke() already dismisses non-resident notifications.
    function activate(n) {
        const act = n.actions.find(a => a.identifier === "default");
        if (act)
            act.invoke();
        else
            n.dismiss();
    }

    function hidePopup(n) {
        popups = popups.filter(p => p.n !== n);
        // transient notifications don't go to the history
        if (n.transient)
            n.expire();
    }

    function dismissPopups() {
        for (const p of popups.slice())
            hidePopup(p.n);
    }

    function appIcon(n) {
        const icon = n.appIcon || DesktopEntries.heuristicLookup(n.desktopEntry || n.appName)?.icon || "";
        if (icon === "")
            return "";
        if (icon.startsWith("/") || icon.includes("://"))
            return icon.startsWith("/") ? "file://" + icon : icon;
        return Quickshell.iconPath(icon, true);
    }

    function ago(n) {
        const t = times[n.id];
        if (!t)
            return "";
        const s = Math.max(0, (now - t) / 1000);
        if (s < 60)
            return "Just now";
        const m = Math.floor(s / 60);
        if (m < 60)
            return m === 1 ? "1 minute ago" : m + " minutes ago";
        const h = Math.floor(m / 60);
        if (h < 24)
            return h === 1 ? "1 hour ago" : h + " hours ago";
        return Qt.formatDateTime(t, "ddd HH:mm");
    }

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;

            const t = Object.assign({}, root.times);
            t[n.id] = new Date();
            root.times = t;

            n.closed.connect(() => {
                root.popups = root.popups.filter(p => p.n !== n);
                const t2 = Object.assign({}, root.times);
                delete t2[n.id];
                root.times = t2;
            });

            const critical = n.urgency === NotificationUrgency.Critical;
            if ((root.dnd && !critical) || Panel.open) {
                if (n.transient)
                    n.expire();
                return;
            }

            // expireTimeout is in seconds; <= 0 means "server default"
            const timeout = n.expireTimeout > 0 ? n.expireTimeout * 1000 : root.defaultTimeout;
            const entry = { n: n, until: critical ? 0 : Date.now() + timeout };
            root.popups = [entry].concat(root.popups.filter(p => p.n !== n));
        }
    }

    // Expire popups; hovering any popup pauses them all.
    Timer {
        interval: 250
        running: root.popups.length > 0
        repeat: true
        onTriggered: {
            const t = Date.now();
            if (root.popupsHovered) {
                // mutate in place: reassigning would rebuild the popups
                for (const p of root.popups)
                    if (p.until !== 0)
                        p.until = Math.max(p.until, t + 2000);
                return;
            }
            for (const p of root.popups.filter(p => p.until !== 0 && p.until <= t))
                root.hidePopup(p.n);
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Connections {
        target: Panel
        function onOpenChanged() {
            root.now = new Date();
            if (Panel.open)
                root.dismissPopups();
        }
    }
}
