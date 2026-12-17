import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "common"
import "widgets"

// Media tab (1000x320) matching the reference layout: drifting background
// shapes, 300px cover visualiser, Now Playing details and the 300px Lyrics
// column, with a centered "Nothing playing" placeholder when idle.
Item {
    id: root

    property bool paneActive: true

    implicitWidth: 1000
    implicitHeight: 320

    BackgroundShapes {
        anchors.fill: parent
        active: root.paneActive
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 28

        CoverVisualiser {
            Layout.fillHeight: true
            Layout.preferredWidth: 300
            Layout.maximumWidth: 300
            paneActive: root.paneActive
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: -56
                opacity: Player.available ? 0 : 1
                visible: opacity > 0
                spacing: 8

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                M3Shape {
                    Layout.alignment: Qt.AlignHCenter
                    implicitSize: 48 * 2 + 56
                    shape: "ClamShell"
                    color: Colors.primary_container

                    DIcon {
                        anchors.centerIn: parent
                        icon: "queue_music"
                        size: 48
                        color: Colors.on_primary_container
                    }
                }

                DText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Nothing playing"
                    color: Colors.on_surface
                    size: 28
                    weight: Font.Medium
                }

                DText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Play something for it to show up here!"
                    color: Colors.on_surface_variant
                    size: 16
                }
            }

            RowLayout {
                anchors.fill: parent
                opacity: Player.available ? 1 : 0
                visible: opacity > 0
                spacing: 28

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                MediaDetails {
                    Layout.fillWidth: true
                    paneActive: root.paneActive
                }

                LyricsPanel {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 300
                    paneActive: root.paneActive
                }
            }
        }
    }
}
