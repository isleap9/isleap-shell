import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Tall media mini-card on the main dashboard tab: cover art inside a
// half-circle progress arc, track info and transport controls. Clicking the
// cover jumps to the Media tab.
StyledRect {
    id: root

    radius: Appearance.radii.cardLarge
    color: Colors.surface_container

    readonly property bool hasPlayer: Player.available
    readonly property bool hasArt: Player.artUrl.length > 0 && coverImage.status === Image.Ready

    signal mediaClicked

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 6

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 150
            implicitHeight: 150

            ArcGauge {
                anchors.centerIn: parent
                width: 150
                height: 150
                value: Player.progress
                strokeWidth: 6
                startAngle: -180
                sweepAngle: 180
                progressColor: Colors.primary
                trackColor: Colors.surface_container_highest
                showTrack: true
            }

            Item {
                anchors.centerIn: parent
                width: 126
                height: 126

                StyledRect {
                    anchors.fill: parent
                    radius: 20
                    color: Colors.surface_container_high
                    visible: !root.hasArt

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: "music_note"
                        size: 48
                        color: Colors.on_surface_variant
                    }
                }

                RoundedImage {
                    id: coverImage
                    anchors.fill: parent
                    visible: root.hasArt
                    radius: 20
                    source: Player.artUrl
                    sourceSize: Qt.size(256, 256)
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.mediaClicked()
                }
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.topMargin: 4
            horizontalAlignment: Text.AlignHCenter
            text: root.hasPlayer ? (Player.title || "Unknown title") : "No media"
            color: Colors.primary
            font.family: Appearance.fonts.ui
            font.pixelSize: 14
            font.weight: Appearance.fonts.weightMedium
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.hasPlayer ? (Player.artist || "Unknown artist") : "Nothing playing"
            color: Colors.secondary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            visible: root.hasPlayer && Player.album.length > 0
            text: Player.album
            color: Colors.outline
            font.family: Appearance.fonts.ui
            font.pixelSize: 11
            elide: Text.ElideRight
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 8

            IconButton {
                diameter: 34
                iconSize: 20
                icon: "skip_previous"
                background: Colors.surface_container_high
                foreground: Colors.on_surface
                enabled: Player.canPrevious
                onClicked: Player.previous()
            }

            IconButton {
                diameter: 44
                iconSize: 24
                icon: Player.playing ? "pause" : "play_arrow"
                background: Colors.primary_container
                foreground: Colors.on_primary_container
                enabled: Player.canToggle
                onClicked: Player.toggle()
            }

            IconButton {
                diameter: 34
                iconSize: 20
                icon: "skip_next"
                background: Colors.surface_container_high
                foreground: Colors.on_surface
                enabled: Player.canNext
                onClicked: Player.next()
            }
        }
    }
}
