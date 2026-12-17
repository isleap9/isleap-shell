import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.components
import qs.config
import qs.services

// "Now Playing" panel on the Media tab: track info, seek bar, transport
// controls (shuffle / previous / play / next / loop) and source player.
ColumnLayout {
    id: root

    spacing: 2

    Text {
        Layout.fillWidth: true
        text: Player.title || "Unknown title"
        color: Colors.on_surface
        font.family: Appearance.fonts.ui
        font.pixelSize: 22
        font.weight: Appearance.fonts.weightMedium
        elide: Text.ElideRight
    }

    Text {
        Layout.fillWidth: true
        text: Player.artist || "Unknown artist"
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: 15
        font.weight: Appearance.fonts.weightMedium
        elide: Text.ElideRight
    }

    Text {
        Layout.fillWidth: true
        visible: Player.album.length > 0
        text: Player.album
        color: Colors.secondary
        font.family: Appearance.fonts.ui
        font.pixelSize: 13
        elide: Text.ElideRight
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 10
        spacing: 10

        Text {
            Layout.preferredWidth: 42
            horizontalAlignment: Text.AlignLeft
            text: seek.dragging
                ? Player.formatTime(seek.previewValue * Player.length)
                : Player.positionText
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 11
            font.weight: Appearance.fonts.weightMedium
        }

        SeekSlider {
            id: seek
            Layout.fillWidth: true
            value: Player.progress
            interactive: Player.canSeek && Player.length > 0
            onReleased: fraction => Player.seek(fraction)
        }

        Text {
            Layout.preferredWidth: 42
            horizontalAlignment: Text.AlignRight
            text: Player.lengthText
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 11
            font.weight: Appearance.fonts.weightMedium
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 10
        spacing: 8

        IconButton {
            diameter: 36
            iconSize: 18
            icon: "shuffle"
            background: Player.shuffle ? Colors.primary_container : Colors.surface_container_high
            foreground: Player.shuffle ? Colors.on_primary_container : Colors.on_surface_variant
            enabled: Player.shuffleSupported
            onClicked: Player.toggleShuffle()
        }

        IconButton {
            diameter: 42
            iconSize: 24
            icon: "skip_previous"
            background: Colors.surface_container_high
            foreground: Colors.on_surface
            enabled: Player.canPrevious
            onClicked: Player.previous()
        }

        IconButton {
            diameter: 54
            iconSize: 28
            icon: Player.playing ? "pause" : "play_arrow"
            background: Colors.primary_container
            foreground: Colors.on_primary_container
            enabled: Player.canToggle
            onClicked: Player.toggle()
        }

        IconButton {
            diameter: 42
            iconSize: 24
            icon: "skip_next"
            background: Colors.surface_container_high
            foreground: Colors.on_surface
            enabled: Player.canNext
            onClicked: Player.next()
        }

        IconButton {
            diameter: 36
            iconSize: 18
            icon: Player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
            background: Player.loopState !== MprisLoopState.None ? Colors.primary_container : Colors.surface_container_high
            foreground: Player.loopState !== MprisLoopState.None ? Colors.on_primary_container : Colors.on_surface_variant
            enabled: Player.loopSupported
            onClicked: Player.cycleLoop()
        }
    }

    Item { Layout.fillHeight: true }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        MaterialIcon {
            icon: "speaker"
            size: 14
            color: Colors.outline
        }

        Text {
            Layout.fillWidth: true
            text: Player.identity.length > 0 ? Player.identity : "Media player"
            color: Colors.outline
            font.family: Appearance.fonts.ui
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }
}
