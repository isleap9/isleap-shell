import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Notification section: title, Clear all and a scrollable list.
ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: "Notifications"
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.sectionTitle
            font.weight: Font.Medium
        }

        Text {
            visible: Notifs.doNotDisturb
            text: "Do not disturb"
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Item {
            Layout.fillWidth: true
        }

        StyledRect {
            id: clearButton

            implicitWidth: clearLabel.implicitWidth + 24
            implicitHeight: 32
            radius: 16
            color: Colors.surface_container_high
            opacity: list.count > 0 ? 1 : 0.45

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            Text {
                id: clearLabel
                anchors.centerIn: parent
                text: "Clear all"
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                font.weight: Font.Medium
            }

            StateLayer {
                radius: 16
                hovered: clearMouse.containsMouse
                pressed: clearMouse.pressed
            }

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                enabled: list.count > 0
                hoverEnabled: enabled
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifs.clearAll()
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        ListView {
            id: list

            anchors.fill: parent
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            model: Notifs.items

            add: Transition {
                Anim {
                    property: "opacity"
                    from: 0
                    to: 1
                    type: Anim.DefaultEffects
                }
            }
            remove: Transition {
                Anim {
                    property: "opacity"
                    from: 1
                    to: 0
                    type: Anim.DefaultEffects
                }
            }
            move: Transition {
                Anim {
                    property: "y"
                    type: Anim.DefaultSpatial
                }
                Anim {
                    property: "opacity"
                    to: 1
                    type: Anim.DefaultEffects
                }
            }
            displaced: Transition {
                Anim {
                    property: "y"
                    type: Anim.DefaultSpatial
                }
                Anim {
                    property: "opacity"
                    to: 1
                    type: Anim.DefaultEffects
                }
            }

            delegate: ControlCenterNotification {
                required property var modelData

                notification: modelData
                width: list.width - (list.contentHeight > list.height ? 10 : 0)
            }
        }

        Item {
            anchors.centerIn: parent
            opacity: list.count === 0 ? 1 : 0
            visible: opacity > 0.001

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                MaterialIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: "notifications_none"
                    size: 34
                    color: Colors.outline
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No notifications"
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.secondary
                }
            }
        }

        ScrollBar {
            flickable: list
            anchors.right: parent.right
            y: list.y
            width: 14
            height: list.height
            z: 10
        }
    }
}
