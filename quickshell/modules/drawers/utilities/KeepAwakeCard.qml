import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.daemons
import qs.services
import "../../../services/UtilitiesHelpers.js" as UtilitiesHelpers

// Keep-awake card backed by the Wayland idle inhibitor. While active, an
// "Active since HH:mm" chip expands below the header row.
StyledRect {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    readonly property bool active: IdleInhibit.inhibitIdle
    readonly property string activeSinceText: UtilitiesHelpers.formatActiveSince(
        IdleInhibit.inhibitingSince,
        Units.twelveHourClock
    )
    property real chipReveal: root.active ? 1 : 0

    implicitHeight: layout.implicitHeight + 32
    radius: screenTokens.radii.card
    color: Colors.surface_container

    Behavior on chipReveal {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            StyledRect {
                implicitWidth: 40
                implicitHeight: 40
                radius: 20
                color: root.active ? Colors.secondary : Colors.secondary_container

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: "coffee"
                    size: 22
                    color: root.active ? Colors.on_secondary : Colors.on_secondary_container
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: "Keep awake"
                    color: Colors.on_surface
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 15
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Text {
                    Layout.fillWidth: true
                    text: root.active ? "Preventing sleep mode" : "Normal power management"
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.secondary
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            M3Switch {
                checked: IdleInhibit.inhibitIdle
                onToggled: checked => IdleInhibit.inhibitIdle = checked
            }
        }

        Item {
            id: chipSlot

            Layout.fillWidth: true
            Layout.preferredHeight: chip.implicitHeight * root.chipReveal
            opacity: root.chipReveal
            visible: root.chipReveal > 0.001
            clip: true

            StyledRect {
                id: chip

                anchors.left: parent.left
                anchors.top: parent.top
                implicitWidth: chipLabel.implicitWidth + 24
                implicitHeight: 28
                radius: 14
                color: Colors.primary

                Text {
                    id: chipLabel
                    anchors.centerIn: parent
                    text: root.activeSinceText
                    color: Colors.on_primary
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                    font.weight: Font.Medium
                }
            }
        }
    }
}
