import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs
import qs.services

// GNOME-style notification: app header with time, summary, body (two
// lines, expandable), image on the right and action buttons.
Rectangle {
    id: root

    required property var notif
    property bool popup: false
    property bool expanded: false
    property color baseColor: Theme.surface

    readonly property bool hovered: hover.hovered
    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    readonly property string appIcon: notif ? Notifs.appIcon(notif) : ""
    // icon-name images (notify-send -i name) that no theme has would show
    // as a checkerboard
    readonly property string imageSrc: {
        const img = notif?.image ?? "";
        return img.startsWith("image://icon/") ? Quickshell.iconPath(img.slice(13), true) : img;
    }
    readonly property bool hasImage: imageSrc !== ""
    readonly property var actions: (notif?.actions ?? []).filter(a => a.identifier !== "default" && a.text !== "")
    readonly property bool expandable: body.truncated || expanded || actions.length > 0

    implicitHeight: col.implicitHeight + 28
    radius: 18
    color: hovered && !popup ? Qt.lighter(baseColor, 1.08) : baseColor
    border.width: popup ? 1 : (critical ? 1 : 0)
    border.color: critical ? Theme.red : Theme.surfaceHover
    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: m => {
            if (m.button === Qt.MiddleButton)
                root.notif.dismiss();
            else
                Notifs.activate(root.notif);
        }
    }

    Column {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14; leftMargin: 16 }
        spacing: 6

        // ── header ──
        Item {
            width: parent.width
            height: 22

            IconImage {
                id: appIconImg
                visible: root.appIcon !== ""
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                implicitSize: root.appIcon !== "" ? 16 : 0
                source: root.appIcon
            }

            Text {
                id: appGlyph
                visible: root.appIcon === ""
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: "󰂚"
                color: Theme.fgDark
                font.family: Theme.font
                font.pixelSize: 14
            }

            Text {
                anchors { left: root.appIcon !== "" ? appIconImg.right : appGlyph.right; leftMargin: 8; right: time.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: root.notif?.appName || "Notification"
                elide: Text.ElideRight
                color: Theme.fgDark
                font.family: Theme.uiFont
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Text {
                id: time
                anchors { right: buttons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: root.notif ? Notifs.ago(root.notif) : ""
                color: Theme.fgDark
                font.family: Theme.uiFont
                font.pixelSize: 11
            }

            Row {
                id: buttons
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4

                CircleButton {
                    visible: root.expandable
                    size: 22
                    iconSize: 10
                    baseColor: Theme.surfaceHover
                    icon: root.expanded ? "" : ""
                    onClicked: root.expanded = !root.expanded
                }

                CircleButton {
                    visible: root.hovered || root.popup
                    size: 22
                    iconSize: 11
                    baseColor: Theme.surfaceHover
                    icon: ""
                    onClicked: root.popup ? Notifs.hidePopup(root.notif) : root.notif.dismiss()
                }
            }
        }

        // ── content ──
        Item {
            width: parent.width
            implicitHeight: Math.max(texts.implicitHeight, root.hasImage ? 48 : 0)

            Column {
                id: texts
                anchors { left: parent.left; right: root.hasImage ? image.left : parent.right; rightMargin: root.hasImage ? 12 : 0 }
                spacing: 3

                Text {
                    width: parent.width
                    text: root.notif?.summary ?? ""
                    visible: text !== ""
                    elide: Text.ElideRight
                    maximumLineCount: root.expanded ? 3 : 1
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    color: Theme.fg
                    font.family: Theme.uiFont
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }

                Text {
                    id: body
                    width: parent.width
                    text: (root.notif?.body ?? "").replace(/\n/g, "<br>")
                    visible: text !== ""
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: root.expanded ? 30 : 2
                    elide: Text.ElideRight
                    color: Theme.fg
                    linkColor: Theme.blue
                    font.family: Theme.uiFont
                    font.pixelSize: 13
                    lineHeight: 1.1
                    onLinkActivated: link => Qt.openUrlExternally(link)
                }
            }

            ClippingRectangle {
                id: image
                visible: root.hasImage
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 48
                height: 48
                radius: 24
                color: "transparent"

                Image {
                    anchors.fill: parent
                    source: root.imageSrc
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(96, 96)
                    asynchronous: true
                }
            }
        }

        // ── actions ──
        Row {
            visible: root.actions.length > 0 && (root.expanded || root.popup)
            width: parent.width
            spacing: 6
            topPadding: 4

            Repeater {
                model: root.actions

                Rectangle {
                    required property var modelData
                    width: (parent.width - parent.spacing * (root.actions.length - 1)) / root.actions.length
                    height: 32
                    radius: 16
                    color: actMouse.containsMouse ? Theme.surfaceAlt : Theme.surfaceHover

                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        text: parent.modelData.text
                        elide: Text.ElideRight
                        color: Theme.fg
                        font.family: Theme.uiFont
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: actMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: parent.modelData.invoke()
                    }
                }
            }
        }
    }
}
