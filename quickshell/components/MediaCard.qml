import QtQuick
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs

// Now-playing card: art, title/artist, play/pause and next.
Rectangle {
    id: root

    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players.find(p => p.playbackState === MprisPlaybackState.Paused) ?? players[0] ?? null

    visible: player !== null && (player.trackTitle ?? "") !== ""
    implicitHeight: 72
    radius: 18
    color: Theme.surface

    ClippingRectangle {
        id: art
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        width: 44
        height: 44
        radius: 8
        color: Theme.surfaceHover

        Text {
            anchors.centerIn: parent
            visible: artImg.status !== Image.Ready
            text: "󰎆"
            color: Theme.fgDark
            font.family: Theme.font
            font.pixelSize: 20
        }

        Image {
            id: artImg
            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(88, 88)
            asynchronous: true
        }
    }

    Column {
        anchors { left: art.right; leftMargin: 12; right: controls.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 2

        Text {
            width: parent.width
            text: root.player?.trackTitle ?? ""
            elide: Text.ElideRight
            color: Theme.fg
            font.family: Theme.uiFont
            font.pixelSize: 14
            font.weight: Font.Bold
        }

        Text {
            width: parent.width
            text: root.player?.trackArtist || root.player?.identity || ""
            elide: Text.ElideRight
            color: Theme.fgDark
            font.family: Theme.uiFont
            font.pixelSize: 12
        }
    }

    MouseArea {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: controls.left }
        cursorShape: Qt.PointingHandCursor
        onClicked: if (root.player?.canRaise) root.player.raise()
    }

    Row {
        id: controls
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 8

        CircleButton {
            size: 38
            iconSize: 13
            baseColor: Theme.surfaceHover
            icon: root.player?.isPlaying ? "" : ""
            onClicked: root.player?.togglePlaying()
        }

        CircleButton {
            size: 38
            iconSize: 13
            visible: root.player?.canGoNext ?? false
            baseColor: Theme.surfaceHover
            icon: ""
            onClicked: root.player?.next()
        }
    }
}
