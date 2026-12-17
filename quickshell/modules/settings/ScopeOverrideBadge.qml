import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Small inline indicator + reset button for a scope-managed setting that has
// an override in the active scope (monitor config/token or global token).
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property string scopeKind: "config"
    property string scopePath: ""

    readonly property bool overridden: root.scopePath.length > 0 && SettingsScope.isOverridden(root.scopeKind, root.scopePath)
    visible: root.overridden
    implicitWidth: root.visible ? badgeRow.implicitWidth : 0
    implicitHeight: 28

    RowLayout {
        id: badgeRow

        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: 8
            height: 8
            radius: 4
            color: Colors.primary
        }

        Item {
            Layout.alignment: Qt.AlignVCenter
            width: 28
            height: 28

            StyledRect {
                anchors.fill: parent
                radius: 14
                color: resetMouse.containsMouse ? Colors.surface_container_highest : "transparent"

                Behavior on color {
                    CAnim {}
                }
            }

            MaterialIcon {
                anchors.centerIn: parent
                icon: "restart_alt"
                size: 18
                color: resetMouse.pressed ? Colors.primary : Colors.on_surface_variant
            }

            StateLayer {
                radius: 14
                hovered: resetMouse.containsMouse
                pressed: resetMouse.pressed
            }

            MouseArea {
                id: resetMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: SettingsScope.resetOverride(root.scopeKind, root.scopePath)
            }
        }
    }
}
