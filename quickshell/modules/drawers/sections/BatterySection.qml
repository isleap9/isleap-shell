import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Battery section: charge level, charging state and battery details.
ColumnLayout {
    id: root

    spacing: 12

    readonly property real level: Math.max(0, Math.min(1, Battery.percentage))

    StyledRect {
        Layout.fillWidth: true
        Layout.preferredHeight: summary.implicitHeight + 32
        radius: Appearance.radii.card
        color: Colors.surface_container_high

        ColumnLayout {
            id: summary

            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                StyledRect {
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    radius: 32
                    color: Battery.available
                        ? (Battery.percent <= 15 && !Battery.charging ? Colors.error_container : Colors.primary_container)
                        : Colors.surface_container_highest

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: Battery.icon
                        size: 32
                        color: Battery.available
                            ? (Battery.percent <= 15 && !Battery.charging ? Colors.on_error_container : Colors.on_primary_container)
                            : Colors.on_surface_variant
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: Battery.available ? Battery.percent + "%" : "No battery"
                        color: Colors.on_surface
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Battery.available ? 28 : 20
                        font.weight: Font.Medium
                    }

                    Text {
                        Layout.fillWidth: true
                        text: Battery.stateText
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.secondary
                    }
                }
            }

            Item {
                visible: Battery.available
                Layout.fillWidth: true
                Layout.preferredHeight: 8

                StyledRect {
                    anchors.fill: parent
                    radius: 4
                    color: Colors.surface_container_highest
                }

                StyledRect {
                    width: parent.width * root.level
                    height: parent.height
                    radius: 4
                    color: Battery.percent <= 15 && !Battery.charging ? Colors.error : Colors.primary

                    Behavior on width {
                        NumberAnimation {
                            duration: Appearance.anim.standard
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                }
            }
        }
    }

    StyledRect {
        Layout.fillWidth: true
        Layout.preferredHeight: details.implicitHeight + 24
        visible: Battery.available
        radius: Appearance.radii.medium
        color: Colors.surface_container_high

        ColumnLayout {
            id: details

            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                visible: Battery.timeText.length > 0
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    text: Battery.charging ? "Time to full" : "Time remaining"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                }

                Text {
                    text: Battery.timeText
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                    font.weight: Font.Medium
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    text: "Power source"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                }

                Text {
                    text: Battery.onBattery ? "Battery" : "AC adapter"
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                    font.weight: Font.Medium
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: Battery.healthAvailable
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    text: "Battery health"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                }

                Text {
                    text: Battery.healthPercent + "%"
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                    font.weight: Font.Medium
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: !Battery.available
        text: "No battery detected. This system is running from a power supply."
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
        wrapMode: Text.WordWrap
    }
}
