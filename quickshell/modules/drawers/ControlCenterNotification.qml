import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.services

// One notification row inside the control center list.
StyledRect {
    id: root

    property var notification: null

    readonly property var actions: notification ? (notification.actions ?? []) : []
    readonly property string appName: notification ? (notification.appName || "") : ""
    readonly property string summary: notification ? (notification.summary || "") : ""
    readonly property string body: notification ? (notification.body || "") : ""
    readonly property string appIcon: notification ? (notification.appIcon || "") : ""

    implicitHeight: contentRow.implicitHeight + 24
    height: implicitHeight
    radius: 20
    color: Colors.surface_container_high

    RowLayout {
        id: contentRow
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 10

        StyledRect {
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            Layout.alignment: Qt.AlignTop
            radius: 18
            color: Colors.surface_container_highest

            Image {
                id: iconImage
                anchors.centerIn: parent
                width: 20
                height: 20
                source: root.appIcon ? Quickshell.iconPath(root.appIcon, true) : ""
                sourceSize.width: 40
                sourceSize.height: 40
                fillMode: Image.PreserveAspectFit
                smooth: true
                visible: status === Image.Ready && source != ""
            }

            MaterialIcon {
                anchors.centerIn: parent
                visible: !iconImage.visible
                icon: "notifications"
                size: 20
                color: Colors.on_surface_variant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    visible: root.appName.length > 0
                    text: root.appName
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Item {
                    id: closeButton
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignTop

                    StyledRect {
                        anchors.fill: parent
                        radius: 12
                        color: closeMouse.containsMouse ? Colors.surface_container_highest : Colors.surface_container_high

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.hover
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.anim.standardCurve
                            }
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: "close"
                        size: 15
                        color: Colors.on_surface_variant
                    }

                    StateLayer {
                        radius: 12
                        hovered: closeMouse.containsMouse
                        pressed: closeMouse.pressed
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifs.dismiss(root.notification)
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.summary
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.body
                font.weight: Font.Medium
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                visible: root.body.length > 0
                text: root.body
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            Row {
                Layout.topMargin: 4
                visible: root.actions.length > 0
                spacing: 6

                Repeater {
                    model: root.actions

                    delegate: StyledRect {
                        id: actionChip

                        required property var modelData

                        implicitWidth: actionLabel.implicitWidth + 20
                        implicitHeight: 26
                        radius: 13
                        color: Colors.surface_container_highest

                        Text {
                            id: actionLabel
                            anchors.centerIn: parent
                            text: actionChip.modelData ? (actionChip.modelData.text || "") : ""
                            color: Colors.on_surface
                            font.family: Appearance.fonts.ui
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }

                        StateLayer {
                            radius: 13
                            hovered: actionMouse.containsMouse
                            pressed: actionMouse.pressed
                        }

                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (actionChip.modelData)
                                    actionChip.modelData.invoke();
                            }
                        }
                    }
                }
            }
        }
    }
}
