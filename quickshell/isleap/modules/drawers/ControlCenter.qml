import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Control center content, shown inside DrawerHost's right-edge drawer card.
Item {
    id: root

    property bool active: false

    signal settingsRequested
    signal powerRequested

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        ControlCenterHeader {
            Layout.fillWidth: true
            onSettingsRequested: root.settingsRequested()
            onPowerRequested: root.powerRequested()
        }

        ControlCenterTiles {
            Layout.fillWidth: true
        }

        ControlCenterSliders {
            Layout.fillWidth: true
        }

        ControlCenterMedia {
            Layout.fillWidth: true
        }

        ControlCenterNotifs {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
