import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../../services/NotifRules.js" as NotifRules

// One notification row inside the control center list.
StyledRect {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var notification: null

    readonly property var actions: notification
        ? Array.from(notification.actions ?? []).filter(action => action && action.identifier !== "default")
        : []
    readonly property string appName: notification ? (notification.appName || "") : ""
    readonly property string summary: notification ? (notification.summary || "") : ""
    readonly property string body: notification ? (notification.body || "") : ""
    readonly property int bodyFormat: NotifRules.isMarkdownBody(root.body) ? Text.MarkdownText : Text.PlainText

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

        NotificationIcon {
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            Layout.alignment: Qt.AlignTop
            diameter: 36
            notification: root.notification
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
                    font.family: screenTokens.fonts.ui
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
                            CAnim {}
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
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
                font.weight: Font.Medium
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: root.bodyFormat
            }

            Text {
                Layout.fillWidth: true
                visible: root.body.length > 0
                text: root.body
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: root.bodyFormat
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
                            font.family: screenTokens.fonts.ui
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
