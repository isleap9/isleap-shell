pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.services

// Session actions shown in the power drawer: lock, suspend, log out, reboot
// and shut down. Destructive actions need a second click to confirm.
Item {
    id: root

    property bool active: false
    property int confirmIndex: -1

    readonly property int rowHeight: 96
    readonly property var actions: [
        {
            icon: "lock",
            label: "Lock",
            description: "Lock the session",
            confirm: false,
            command: ["hyprlock"]
        },
        {
            icon: "bedtime",
            label: "Suspend",
            description: "Suspend the system",
            confirm: true,
            command: ["systemctl", "suspend"]
        },
        {
            icon: "logout",
            label: "Log out",
            description: "Exit the session",
            confirm: true,
            command: ["hyprctl", "dispatch", "hl.dsp.exit()"]
        },
        {
            icon: "restart_alt",
            label: "Reboot",
            description: "Restart the computer",
            confirm: true,
            command: ["systemctl", "reboot"]
        },
        {
            icon: "power_settings_new",
            label: "Shut down",
            description: "Power off the computer",
            confirm: true,
            command: ["systemctl", "poweroff"]
        }
    ]

    implicitWidth: 616
    implicitHeight: root.rowHeight

    onActiveChanged: {
        if (!active) {
            confirmIndex = -1;
            confirmTimer.stop();
        }
    }

    function trigger(index: int): void {
        const action = root.actions[index];
        if (!action)
            return;
        if (action.confirm && root.confirmIndex !== index) {
            root.confirmIndex = index;
            confirmTimer.restart();
            return;
        }
        confirmTimer.stop();
        root.confirmIndex = -1;
        Drawers.close();
        if (action.command && action.command.length > 0)
            Quickshell.execDetached(action.command);
    }

    Timer {
        id: confirmTimer
        interval: 3500
        repeat: false
        onTriggered: root.confirmIndex = -1
    }

    RowLayout {
        anchors.fill: parent
        spacing: 10

        Repeater {
            model: root.actions

            delegate: Item {
                id: actionButton

                required property var modelData
                required property int index
                readonly property bool confirming: root.confirmIndex === index

                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitWidth: 100
                implicitHeight: root.rowHeight

                StyledRect {
                    id: background
                    anchors.fill: parent
                    radius: 24
                    color: actionButton.confirming
                        ? Colors.error_container
                        : mouse.containsMouse
                            ? Colors.surface_container_high
                            : Colors.surface_container
                    scale: mouse.pressed ? 0.95 : 1.0

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.standard
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: Appearance.anim.hover
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 6

                    MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        icon: actionButton.confirming ? "check" : actionButton.modelData.icon
                        size: 28
                        color: actionButton.confirming ? Colors.on_error_container : Colors.on_surface

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.hover
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.anim.standardCurve
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: actionButton.confirming ? "Confirm" : actionButton.modelData.label
                        color: actionButton.confirming ? Colors.on_error_container : Colors.on_surface
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.secondary
                        font.weight: Font.Medium

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.hover
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.anim.standardCurve
                            }
                        }
                    }
                }

                StateLayer {
                    visible: !actionButton.confirming
                    radius: background.radius
                    hovered: mouse.containsMouse
                    pressed: mouse.pressed
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.trigger(actionButton.index)
                }
            }
        }
    }
}
