import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var client: null
    property bool moveToWsExpanded: false

    anchors.fill: parent
    spacing: 6

    RowLayout {
        Layout.topMargin: 16
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        spacing: 10

        Text {
            Layout.fillWidth: true
            text: "Move to workspace"
            elide: Text.ElideRight
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
        }

        StyledRect {
            implicitWidth: 44
            implicitHeight: 32
            radius: 10
            color: Colors.primary

            DashState {
                anchors.fill: parent
                radius: 10
                color: Colors.on_primary
                onClicked: root.moveToWsExpanded = !root.moveToWsExpanded
            }

            MaterialIcon {
                anchors.centerIn: parent
                icon: root.moveToWsExpanded ? "expand_more" : "keyboard_arrow_right"
                size: 22
                color: Colors.on_primary
            }
        }
    }

    GridLayout {
        id: wsGrid

        Layout.fillWidth: true
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        Layout.bottomMargin: root.moveToWsExpanded ? 8 : 0
        Layout.preferredHeight: root.moveToWsExpanded ? implicitHeight : 0
        opacity: root.moveToWsExpanded ? 1 : 0
        clip: true
        columns: 5
        rowSpacing: 6
        columnSpacing: 6

        Behavior on Layout.preferredHeight {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on Layout.bottomMargin {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Repeater {
            model: 10

            delegate: WButton {
                id: wsButton

                required property int index

                readonly property int wsId: Math.floor((Math.max(1, Hypr.activeWsNumber) - 1) / 10) * 10 + index + 1
                readonly property bool isCurrent: root.client?.workspace?.address === String(wsId)

                Layout.fillWidth: true
                text: String(wsId)
                buttonEnabled: !isCurrent && !!root.client
                background: isCurrent ? Colors.surface_container_highest : Colors.tertiary_container
                textColor: isCurrent ? Colors.on_surface : Colors.on_tertiary_container
                onClicked: {
                    if (root.client)
                        Hypr.moveWindowToWorkspace(root.client.address, wsId, true);
                }
            }
        }
    }

    RowLayout {
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        Layout.bottomMargin: 16
        spacing: 6

        WButton {
            Layout.fillWidth: true
            text: root.client?.lastIpcObject?.floating ? "Tile" : "Float"
            buttonEnabled: !!root.client
            background: Colors.secondary_container
            textColor: Colors.on_secondary_container
            onClicked: {
                if (root.client)
                    Hypr.toggleWindowFloat(root.client.address);
            }
        }

        WButton {
            Layout.fillWidth: true
            visible: !!root.client?.lastIpcObject?.floating
            text: root.client?.lastIpcObject?.pinned ? "Unpin" : "Pin"
            buttonEnabled: !!root.client
            background: Colors.secondary_container
            textColor: Colors.on_secondary_container
            onClicked: {
                if (root.client)
                    Hypr.toggleWindowPin(root.client.address);
            }
        }

        WButton {
            Layout.fillWidth: true
            text: "Kill"
            buttonEnabled: !!root.client
            background: Colors.error_container
            textColor: Colors.on_error_container
            onClicked: {
                if (root.client)
                    Hypr.killWindow(root.client.address);
            }
        }
    }

    component WButton: StyledRect {
        id: button

        property string text: ""
        property color textColor: Colors.on_surface
        property color background: Colors.secondary_container
        property bool buttonEnabled: true

        signal clicked

        implicitHeight: 32
        radius: 12
        color: button.background
        opacity: button.buttonEnabled ? 1 : 0.45

        DashState {
            anchors.fill: parent
            radius: button.radius
            disabled: !button.buttonEnabled
            color: button.textColor
            onClicked: button.clicked()
        }

        Text {
            anchors.centerIn: parent
            text: button.text
            color: button.textColor
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
        }
    }
}
