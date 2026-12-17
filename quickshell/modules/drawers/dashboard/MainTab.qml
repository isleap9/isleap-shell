import QtQuick
import QtQuick.Layouts
import "widgets"

// Main dashboard tab laid out like the reference grid: weather (275) and user
// card (340) on the top row; clock (110), calendar (flex) and resource rings
// on the second row; a 200px media card spanning both rows on the right.
GridLayout {
    id: root

    property bool paneActive: true

    signal weatherClicked
    signal mediaClicked

    rowSpacing: 12
    columnSpacing: 12

    UserCard {
        Layout.column: 2
        Layout.columnSpan: 3
        Layout.preferredWidth: 340
        Layout.fillHeight: true
        paneActive: root.paneActive
    }

    SmallWeatherCard {
        Layout.row: 0
        Layout.columnSpan: 2
        Layout.preferredWidth: 275
        Layout.preferredHeight: implicitHeight
        paneActive: root.paneActive
        onClicked: root.weatherClicked()
    }

    ClockCard {
        Layout.row: 1
        Layout.preferredWidth: 110
        Layout.fillHeight: true
        paneActive: root.paneActive
    }

    CalendarCard {
        Layout.row: 1
        Layout.column: 1
        Layout.columnSpan: 3
        Layout.fillWidth: true
        Layout.preferredHeight: implicitHeight
        paneActive: root.paneActive
    }

    ResourceRingsCard {
        Layout.row: 1
        Layout.column: 4
        Layout.preferredWidth: implicitWidth
        Layout.fillHeight: true
        paneActive: root.paneActive
    }

    MediaMiniCard {
        Layout.row: 0
        Layout.column: 5
        Layout.rowSpan: 2
        Layout.preferredWidth: 200
        Layout.fillHeight: true
        paneActive: root.paneActive
        onMediaClicked: root.mediaClicked()
    }
}
