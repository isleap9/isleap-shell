import QtQuick
import QtQuick.Layouts
import "widgets"

// Main dashboard tab: weather + user on the top row, clock + calendar +
// resource rings below, and a full-height media mini card on the right.
Item {
    id: root

    signal weatherClicked
    signal mediaClicked

    implicitWidth: 824
    implicitHeight: 372

    RowLayout {
        anchors.fill: parent
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 108
                Layout.maximumHeight: 108
                Layout.fillHeight: false
                spacing: 12

                SmallWeatherCard {
                    Layout.preferredWidth: 280
                    Layout.fillHeight: true
                    onClicked: root.weatherClicked()
                }

                UserCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 100
                spacing: 12

                ClockCard {
                    Layout.preferredWidth: 100
                    Layout.fillHeight: true
                }

                CalendarCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                ResourceRingsCard {
                    Layout.preferredWidth: 100
                    Layout.fillHeight: true
                }
            }
        }

        MediaMiniCard {
            Layout.preferredWidth: 200
            Layout.fillHeight: true
            onMediaClicked: root.mediaClicked()
        }
    }
}
