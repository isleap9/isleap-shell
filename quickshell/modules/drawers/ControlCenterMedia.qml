import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// MPRIS media card: art, title, artist, previous/play/next and progress.
StyledRect {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    implicitHeight: 132
    radius: screenTokens.radii.card
    color: Colors.surface_container_high

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        StyledRect {
            Layout.preferredWidth: 72
            Layout.preferredHeight: 72
            Layout.alignment: Qt.AlignVCenter
            radius: 18
            color: Colors.surface_container_highest
            clip: true

            Image {
                id: artImage
                anchors.fill: parent
                source: Player.available ? Player.artUrl : ""
                sourceSize.width: 144
                sourceSize.height: 144
                fillMode: Image.PreserveAspectCrop
                smooth: true
                asynchronous: true
                visible: status === Image.Ready && source != ""
            }

            MaterialIcon {
                anchors.centerIn: parent
                visible: !artImage.visible
                icon: Player.available ? "music_note" : "headphones"
                size: 30
                color: Colors.on_surface_variant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: Player.available ? Player.title : "Nothing playing"
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: 15
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                Layout.fillWidth: true
                text: Player.available ? (Player.artist || Player.identity) : "No media player"
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.secondary
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Item {
                Layout.fillHeight: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                IconButton {
                    diameter: 32
                    iconSize: 18
                    icon: "skip_previous"
                    background: Colors.surface_container_highest
                    foreground: Colors.on_surface
                    enabled: Player.available && Player.canPrevious
                    onClicked: Player.previous()
                }

                IconButton {
                    diameter: 36
                    iconSize: 22
                    icon: Player.playing ? "pause" : "play_arrow"
                    background: Player.playing ? Colors.primary : Colors.primary_container
                    foreground: Player.playing ? Colors.on_primary : Colors.on_primary_container
                    enabled: Player.available && Player.canToggle
                    onClicked: Player.toggle()
                }

                IconButton {
                    diameter: 32
                    iconSize: 18
                    icon: "skip_next"
                    background: Colors.surface_container_highest
                    foreground: Colors.on_surface
                    enabled: Player.available && Player.canNext
                    onClicked: Player.next()
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    visible: Player.available && Player.length > 0
                    text: Player.available && Player.length > 0
                        ? Player.positionText + " / " + Player.lengthText
                        : ""
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 11
                }
            }

            Item {
                id: progressBar

                visible: Player.available
                Layout.fillWidth: true
                Layout.preferredHeight: 16

                StyledRect {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 5
                    radius: 2.5
                    color: Colors.surface_container_highest
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: progressBar.width * Player.progress
                    height: 5
                    radius: 2.5
                    color: Colors.primary

                    Behavior on width {
                        Anim {
                            type: Anim.StandardLarge
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: Player.available && Player.canSeek
                    hoverEnabled: enabled
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: point => Player.seek(point.x / Math.max(1, progressBar.width))
                }
            }
        }
    }
}
