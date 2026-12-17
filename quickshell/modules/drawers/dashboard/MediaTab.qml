import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "widgets"

// Media tab: cover visualiser on the left; on the right either a "nothing
// playing" placeholder or the Now Playing / Lyrics switchable panel.
Item {
    id: root

    property string view: "details"

    implicitWidth: 824
    implicitHeight: 348

    RowLayout {
        anchors.fill: parent
        spacing: 20

        CoverVisualiser {
            Layout.preferredWidth: 296
            Layout.fillHeight: true
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                visible: !Player.available
                spacing: 8

                StyledRect {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 76
                    implicitHeight: 76
                    radius: 38
                    color: Colors.primary_container

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: "queue_music"
                        size: 36
                        color: Colors.on_primary_container
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Nothing playing"
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 20
                    font.weight: Appearance.fonts.weightMedium
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Play something for it to show up here!"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                }
            }

            ColumnLayout {
                anchors.fill: parent
                visible: Player.available
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Chip {
                        label: "Now Playing"
                        selected: root.view === "details"
                        onClicked: root.view = "details"
                    }

                    Chip {
                        label: "Lyrics"
                        selected: root.view === "lyrics"
                        onClicked: root.view = "lyrics"
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.maximumWidth: 180
                        text: Player.identity
                        color: Colors.outline
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    MediaDetails {
                        anchors.fill: parent
                        visible: root.view === "details"
                    }

                    LyricsPanel {
                        anchors.fill: parent
                        visible: root.view === "lyrics"
                    }
                }
            }
        }
    }
}
